import CoreData
import SwiftUI

/// What the "Last saved" row on Today points at. It stays until the next save, or for half a minute.
struct LastSaved: Identifiable {
    /// `deleteAgain` is the undo of bringing an entry back: it goes the way of any delete, so the entry is kept
    /// in Recently deleted. `delete` is for an entry just made, which leaves no copy.
    enum Undo { case delete, deleteAgain, resumeSleep, backToSleep, none }
    var id = UUID()
    let events: [Event]
    let undo: Undo
}

/// All writes go through here, so new objects always land in the same
/// store (private or shared) as the family they belong to.
@MainActor
final class FamilyStore: ObservableObject {
    let persistence: Persistence
    var context: NSManagedObjectContext { persistence.viewContext }

    @Published var lastSaved: LastSaved? {
        didSet {
            if lastSaved != nil { justDeleted = nil }
            // Said aloud for VoiceOver, which would otherwise hear nothing when a save lands.
            if let saved = lastSaved, saved.id != oldValue?.id {
                let what = saved.events.count == 1 ? (saved.events.first.map { $0.isLive ? $0.summary : "" } ?? "") : "\(saved.events.count) entries"
                announce(what.isEmpty ? "Saved" : "Saved. \(what). Undo is on Today.")
            }
            if lastSaved?.id != oldValue?.id { clearLater() }
        }
    }
    /// The entry just deleted, so Today can offer to bring it back.
    @Published var justDeleted: DeletedEntry? {
        didSet {
            if justDeleted != nil { announce("Deleted. Undo is at the bottom of the screen.") }
            if justDeleted?.id != oldValue?.id { clearLater() }
        }
    }

    /// How long the Last saved and Deleted bars stay before they go by themselves (Clara, 15 November 2026).
    /// Long enough to read the bar and reach Undo. The entry is still in History, and a deleted one in
    /// Recently deleted.
    static let barStays: Duration = .seconds(30)
    private var clearing: Task<Void, Never>?

    /// Starts the count again for whichever bar is showing. With VoiceOver on the bars stay, since a bar that
    /// goes while it is being read out takes its Undo with it.
    private func clearLater() {
        clearing?.cancel()
        guard lastSaved != nil || justDeleted != nil else { return }
        clearing = Task { [weak self] in
            try? await Task.sleep(for: Self.barStays)
            guard !Task.isCancelled, let self, !UIAccessibility.isVoiceOverRunning else { return }
            withAnimation(.easeOut(duration: 0.3)) {
                self.lastSaved = nil
                self.justDeleted = nil
            }
        }
    }

    /// Starts Last saved's half a minute again, for a save that kept Today covered for a while.
    func keepSavedBar() { clearLater() }

    private func announce(_ text: String) {
        guard UIAccessibility.isVoiceOverRunning else { return }
        UIAccessibility.post(notification: .announcement, argument: text)
    }
    /// True for the made-up sample family, which lives in memory only.
    var isSample = false
    /// Who new entries are marked as added by. Nil uses the name in Settings.
    var authorOverride: String?
    /// What this person can do in the family on screen. Kept up to date by `refreshRole()`.
    @Published var role: Role = .parent
    /// For looking at the helper and viewer versions without a second iPhone.
    var roleOverride: Role?
    /// Where copies of the family are kept on this phone.
    var backups = BackupShelf.standard
    /// Set when a family this person had joined is no longer on the phone, and they didn't leave it themselves.
    @Published var removedNotice = false

    var author: String? {
        if let authorOverride { return authorOverride }
        let name = (UserDefaults.standard.string(forKey: "yourName") ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }
    private var changeObserver: Watching?
    private var cacheObserver: Watching?
    private var familyCache: Family?

    init(persistence: Persistence = .shared) {
        self.persistence = persistence
        // Views that read through the store (status lines, cards) must refresh on any
        // change, including ones Core Data does not report on the child itself, such as
        // a sleep ending, or an edit merged in from another phone.
        // Straight away, on the same thread, so nothing reads a family that has just changed.
        cacheObserver = Watching(
            forName: .NSManagedObjectContextObjectsDidChange, object: persistence.viewContext, queue: nil
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.familyCache = nil
                self?.found = [:]
            }
        }
        changeObserver = Watching(
            forName: .NSManagedObjectContextObjectsDidChange,
            object: persistence.viewContext,
            queue: .main
        ) { [weak self] note in
            // Entries that have just arrived, from this phone or another.
            let arrived = Set((note.userInfo?[NSInsertedObjectsKey] as? Set<NSManagedObject> ?? [])
                .compactMap { ($0 as? Event)?.id })
            let many = (note.userInfo?[NSInsertedObjectsKey] as? Set<NSManagedObject> ?? []).count > 50
            MainActor.assumeIsolated {
                guard let self else { return }
                self.familyCache = nil
                self.found = [:]
                // A big batch has just come in from iCloud or an import: read it in one go.
                if many { self.warm() }
                self.objectWillChange.send()
                self.mergeCopies(of: arrived)
                // The same thing logged by two people at once: see Twins.swift. Not for a big batch, which is
                // history arriving on a new phone or an import, not something just logged.
                if !many { self.mergeTwins(of: arrived) }
                self.refreshRole()
                // A rule saved on another phone has just arrived, or one saved here needs none of this.
                if !self.isSample, !self.context.hasChanges { self.syncMedicineRules() }
                LiveTimers.shared.sync(with: self)
            }
        }
        warm()
    }

    /// Answers to "which entry is the latest", kept until anything changes. Today asks these several times a
    /// second, and each one looks through every entry the child has, which is thousands after an import.
    private var found: [String: Event?] = [:]

    private func remembered(_ what: String, for child: Child, _ find: () -> Event?) -> Event? {
        let key = what + "|" + child.objectID.uriRepresentation().absoluteString
        // With a change not yet saved, nothing has said so yet: look afresh, and remember nothing.
        if context.hasChanges { return find() }
        if let hit = found[key] { return hit }
        let event = find()
        found[key] = event
        return event
    }

    /// Reads every entry from disk in one go. Without this the first look through a child's entries reads
    /// them one at a time, which is slow enough after a big import to make the app stutter as it opens.
    func warm() {
        let request = NSFetchRequest<Event>(entityName: "Event")
        request.returnsObjectsAsFaults = false
        request.relationshipKeyPathsForPrefetching = ["children"]
        // Held on to: Core Data forgets what nothing is holding, and would read each one again singly.
        held = (try? context.fetch(request)) ?? []
    }
    private var held: [Event] = []

    /// The family on screen: a shared family if this person joined one, otherwise their own.
    func currentFamily() -> Family {
        if let family = existingFamily() { return family }

        let family = Family(context: context)
        family.id = UUID()
        family.name = "Our family"
        family.createdAt = .now
        if let store = persistence.privateStore { context.assign(family, to: store) }
        persistence.save()
        return family
    }

    /// The family on screen, if there is one yet. Never makes one.
    /// Kept between calls, and forgotten whenever anything in the database changes.
    func existingFamily() -> Family? {
        if let cached = familyCache, cached.managedObjectContext != nil, !cached.isDeleted { return cached }
        familyCache = findFamily()
        return familyCache
    }

    private func findFamily() -> Family? {
        let request = NSFetchRequest<Family>(entityName: "Family")
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: true)]
        let families = (try? context.fetch(request)) ?? []
        if let joined = families.first(where: { $0.objectID.persistentStore == persistence.sharedStore }) {
            return joined
        }
        return families.first
    }

    func place(_ object: NSManagedObject, with family: Family) {
        if let store = family.objectID.persistentStore {
            context.assign(object, to: store)
        }
    }

    @discardableResult
    func addChild(name: String, birthDate: Date, colourIndex: Int,
                  feeding: Feeding? = nil, pottyTraining: Bool = false) -> Child {
        let family = currentFamily()
        let child = Child(context: context)
        place(child, with: family)
        child.id = UUID()
        child.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        child.birthDate = birthDate
        child.colourIndex = Int16(colourIndex)
        child.createdAt = .now
        child.feeding = feeding
        child.pottyTraining = pottyTraining
        child.family = family
        // Their medallion is made now and written down, so it never changes under them.
        child.fixMedallion()
        persistence.save()
        return child
    }

    @discardableResult
    func log(_ kind: EventKind,
             for children: [Child],
             at start: Date = .now,
             end: Date? = nil,
             amountML: Double = 0,
             detail: String? = nil,
             note: String? = nil,
             dose: String? = nil,
             value: Double = 0) -> Event {
        let family = currentFamily()
        let event = Event(context: context)
        place(event, with: family)
        event.id = UUID()
        event.kind = kind
        event.startedAt = start
        event.endedAt = end
        event.amountML = amountML
        event.detail = detail
        event.note = note
        event.dose = dose
        event.value = value
        event.createdAt = .now
        event.loggedBy = author
        event.loggedByID = stampID
        event.family = family
        event.children = Set(children)
        persistence.save()
        return event
    }

    /// One entry per child, so each can be edited on its own. This is what the log sheet calls.
    @discardableResult
    func logEach(_ kind: EventKind,
                 for children: [Child],
                 at start: Date = .now,
                 end: Date? = nil,
                 amountML: Double = 0,
                 detail: String? = nil,
                 note: String? = nil,
                 dose: String? = nil,
                 value: Double = 0) -> [Event] {
        let events = children.map {
            log(kind, for: [$0], at: start, end: end, amountML: amountML, detail: detail, note: note, dose: dose, value: value)
        }
        lastSaved = LastSaved(events: events, undo: .delete)
        return events
    }

    /// Twins fed together: one bottle each, with their own amounts.
    @discardableResult
    func logBottles(_ amounts: [(child: Child, ml: Double)], at start: Date, detail: String?, note: String?) -> [Event] {
        let events = amounts.map { log(.bottle, for: [$0.child], at: start, amountML: $0.ml, detail: detail, note: note) }
        lastSaved = LastSaved(events: events, undo: .delete)
        return events
    }

    // MARK: Breastfeed timers

    /// A feed whose timer has not been finished. One per child.
    func activeFeed(for child: Child) -> Event? {
        remembered("feed", for: child) { (child.events ?? []).first { $0.isRunningFeed } }
    }

    /// Starts a side, or pauses it if it is the one running. Starting one side stops the other.
    /// A new feed starts at `at`: earlier than now when it was started late on the Watch.
    func tapFeedSide(_ side: String, for child: Child, at: Date = .now) {
        let started = activeFeed(for: child) == nil
        let feed = activeFeed(for: child) ?? log(.breastfeed, for: [child], at: min(at, .now))
        bank(feed)
        if feed.runningSide == side {
            feed.runningSide = nil
            feed.sideStartedAt = nil
        } else {
            feed.runningSide = side
            feed.sideStartedAt = started ? min(at, .now) : .now
        }
        persistence.save()
    }

    /// Puts a running feed back on a side, or paused: Undo of a side tapped on the Watch.
    func setFeedSide(_ side: String?, for child: Child) {
        guard let feed = activeFeed(for: child) else { return }
        bank(feed)
        feed.runningSide = side
        feed.sideStartedAt = side == nil ? nil : .now
        persistence.save()
    }

    func finishFeed(for child: Child) {
        guard let feed = activeFeed(for: child) else { return }
        bank(feed)
        feed.runningSide = nil
        feed.sideStartedAt = nil
        feed.endedAt = .now
        let left = feed.leftSeconds > 0, right = feed.rightSeconds > 0
        feed.detail = left && right ? "Both" : (right ? "Right" : "Left")
        persistence.save()
        lastSaved = LastSaved(events: [feed], undo: .none)
    }

    /// A timer started by mistake leaves no entry.
    func discardFeed(for child: Child) {
        guard let feed = activeFeed(for: child) else { return }
        context.delete(feed)
        persistence.save()
    }

    /// Adds the stretch that is running to its side's total.
    private func bank(_ feed: Event) {
        guard let side = feed.runningSide, let since = feed.sideStartedAt else { return }
        let extra = max(Date.now.timeIntervalSince(since), 0)
        if side == "Left" { feed.leftSeconds += extra } else { feed.rightSeconds += extra }
        feed.sideStartedAt = .now
    }

    // MARK: Children

    /// Hides a child from Today and keeps everything logged for them.
    func setArchived(_ archived: Bool, for child: Child) {
        if archived {
            if let sleep = activeSleep(for: child) { sleep.endedAt = .now }
            finishFeed(for: child)
            lastSaved = nil
        }
        child.archived = archived
        persistence.save()
    }

    /// Weights, oldest first, for the growth chart.
    func weights(for child: Child) -> [Event] {
        (child.events ?? [])
            .filter { $0.kind == .weight && $0.value > 0 && $0.startedAt != nil }
            .sorted { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }
    }

    /// Milestones in order.
    func milestones(for child: Child) -> [Event] {
        (child.events ?? [])
            .filter { $0.kind == .milestone }
            .sorted { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }
    }

    /// Call after changing an existing entry's fields.
    func saveEdit(_ event: Event) {
        persistence.save()
        lastSaved = LastSaved(events: [event], undo: .none)
    }

    /// Undoes one of the entries just saved and leaves the others as they are.
    func undo(_ event: Event) {
        guard let saved = lastSaved, saved.events.contains(event) else { return }
        forget(event)
        guard event.isLive else { return }
        apply(saved.undo, to: [event])
        persistence.save()
    }

    /// Takes one entry off the "Last saved" list without changing it.
    func forget(_ event: Event) {
        guard let saved = lastSaved else { return }
        let rest = saved.events.filter { $0 != event }
        guard rest.count != saved.events.count else { return }
        if rest.isEmpty {
            lastSaved = nil
        } else {
            // The same save, less one: keep its id so nothing reacts as if to a new save.
            var fewer = LastSaved(events: rest, undo: saved.undo)
            fewer.id = saved.id
            lastSaved = fewer
        }
    }

    func undoLastSaved() {
        guard let saved = lastSaved else { return }
        lastSaved = nil
        apply(saved.undo, to: saved.events.filter(\.isLive))
        persistence.save()
    }

    private func apply(_ undo: LastSaved.Undo, to live: [Event]) {
        switch undo {
        case .delete: live.forEach(context.delete)
        // An entry brought back and then undone was once deleted for good, with no copy kept (review, 4 December 2026).
        case .deleteAgain: live.forEach(delete)
        case .resumeSleep: live.forEach { $0.endedAt = nil }
        case .backToSleep:
            // Take the last waking out again and end the sleep where it was.
            for sleep in live {
                var wakings = sleep.wakingIntervals
                guard let last = wakings.popLast() else { continue }
                sleep.endedAt = last.start
                sleep.wakings = wakings.map { "\(Int($0.start.timeIntervalSince1970))-\(Int($0.end.timeIntervalSince1970))" }.joined(separator: ",")
            }
        case .none: break
        }
    }

    /// Sleep is a timer: start now, finish later. One open sleep per child.
    /// `at` is earlier than now for a sleep started late on the Watch.
    func startSleep(for child: Child, at: Date = .now) {
        guard activeSleep(for: child) == nil else { return }
        if lastSaved?.undo == .resumeSleep { lastSaved = nil }
        // The Deleted bar lasts until the next save, and this is one.
        justDeleted = nil
        log(.sleep, for: [child], at: min(at, .now))
    }

    /// Starts several children's sleep at once (twins going down together).
    func startSleep(for children: [Child]) {
        let awake = children.filter { activeSleep(for: $0) == nil }
        guard !awake.isEmpty else { return }
        if lastSaved?.undo == .resumeSleep { lastSaved = nil }
        justDeleted = nil
        awake.forEach { log(.sleep, for: [$0], at: .now) }
        let started = awake.compactMap(activeSleep(for:))
        if started.count > 1 { lastSaved = LastSaved(events: started, undo: .delete) }
    }

    /// A sleep that ended at night in the last 90 minutes: the child probably
    /// woke and is going back down, so it can carry on as one sleep.
    func recentNightSleep(for child: Child, now: Date = .now) -> Event? {
        guard let last = latest(.sleep, for: child), let end = last.endedAt,
              now.timeIntervalSince(end) < 90 * 60 else { return nil }
        let hour = Calendar.current.component(.hour, from: end)
        return hour >= 19 || hour < 7 ? last : nil
    }

    /// Back to sleep after a night waking: the same sleep carries on, with the waking in it.
    /// `at` is earlier than now when the child went back down a few minutes ago.
    func resumeSleep(_ sleep: Event, at: Date = .now) {
        guard let end = sleep.endedAt, sleep.isLive else { return }
        sleep.addWaking(from: end, to: max(min(at, .now), end))
        sleep.endedAt = nil
        persistence.save()
        lastSaved = LastSaved(events: [sleep], undo: .backToSleep)
    }

    /// `at` is earlier than now when the child woke a few minutes ago; never before the sleep began.
    func endSleep(for child: Child, at: Date = .now) {
        guard let sleep = activeSleep(for: child) else { return }
        sleep.endedAt = max(min(at, .now), sleep.startedAt ?? at)
        persistence.save()
        // Twins waking together: sleeps stopped within two minutes share one Undo.
        var together = [sleep]
        if let saved = lastSaved, saved.undo == .resumeSleep {
            let recent = saved.events.filter { event in
                event.isLive && event != sleep
                    && (event.endedAt.map { Date.now.timeIntervalSince($0) < 120 } ?? false)
            }
            together = recent + together
        }
        lastSaved = LastSaved(events: together, undo: .resumeSleep)
    }

    /// A stray tap on "Start sleep" leaves no entry.
    func cancelSleep(for child: Child) {
        guard let sleep = activeSleep(for: child) else { return }
        // A helper can end a sleep someone else started, but not make it vanish.
        guard canChange(sleep) else { endSleep(for: child); return }
        context.delete(sleep)
        persistence.save()
    }

    /// A timer left running for 14 hours or more.
    func staleSleep(among children: [Child], hours: Double = 14) -> Event? {
        children.compactMap { activeSleep(for: $0) }
            .first { ($0.startedAt ?? .now) < Date.now.addingTimeInterval(-hours * 3600) }
    }

    /// A breastfeed timer left running for 90 minutes or more.
    func staleFeed(among children: [Child], minutes: Double = 90) -> Event? {
        children.compactMap { activeFeed(for: $0) }
            .first { ($0.startedAt ?? .now) < Date.now.addingTimeInterval(-minutes * 60) }
    }

    /// The child most recently logged for this activity.
    func lastChild(for kind: EventKind, among children: [Child]) -> Child? {
        children
            .compactMap { child in latest(kind, for: child)?.startedAt.map { (child, $0) } }
            .max { $0.1 < $1.1 }?.0
    }

    /// The most recent dose of a medicine by name, for the "too soon?" question.
    func lastDose(of medicine: String, for child: Child) -> Event? {
        let wanted = medicine.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return (child.events ?? [])
            .filter { $0.kind == .medicine && ($0.detail ?? "").lowercased() == wanted }
            .max { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }
    }

    /// The first weight logged for a child, used for "change since".
    func firstWeight(for child: Child) -> Event? {
        (child.events ?? [])
            .filter { $0.kind == .weight && $0.value > 0 }
            .min { ($0.startedAt ?? .distantFuture) < ($1.startedAt ?? .distantFuture) }
    }

    /// The child's potty stickers, oldest first. Accidents never appear here.
    func stickers(for child: Child) -> [Event] {
        (child.events ?? [])
            // Potty tries, and brushing teeth (Tom, 17 November 2026): one stamp book for both.
            .filter { ($0.kind == .potty || ($0.kind == .care && $0.detail == CareItem.brushing.key)) && !($0.sticker ?? "").isEmpty }
            .sorted { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }
    }

    func setSticker(_ sticker: String, on event: Event) {
        guard event.isLive else { return }
        event.sticker = sticker
        persistence.save()
    }

    func events(for child: Child, since: Date) -> [Event] {
        (child.events ?? []).filter { ($0.startedAt ?? .distantPast) >= since }
    }

    func activeSleep(for child: Child) -> Event? {
        remembered("sleep", for: child) { (child.events ?? []).first { $0.kind == .sleep && $0.endedAt == nil } }
    }

    func latest(_ kind: EventKind, for child: Child) -> Event? {
        remembered("latest " + kind.rawValue, for: child) {
            (child.events ?? [])
                .filter { $0.kind == kind }
                .max { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }
        }
    }

    /// The most recent entry of any kind, for the status line when there is no feed yet.
    func latest(for child: Child) -> Event? {
        remembered("latest", for: child) {
            (child.events ?? [])
                .filter { $0.kind != .milestone && !$0.isBooked }
                .max { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }
        }
    }

    /// The latest sleep that began in the daytime in the last two weeks: a child with one naps, so their card
    /// on Today keeps its sleep button through the day.
    func lastNap(for child: Child, now: Date = .now) -> Event? {
        remembered("nap", for: child) {
            let from = now.addingTimeInterval(-14 * 86400)
            return (child.events ?? [])
                .filter { event in
                    guard event.kind == .sleep, event.isLive, let start = event.startedAt, start > from else { return false }
                    return (8..<17).contains(Calendar.current.component(.hour, from: start))
                }
                .max { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }
        }
    }

    /// When the child last woke: the latest end of any sleep.
    func lastWoke(for child: Child) -> Date? {
        remembered("woke", for: child) {
            (child.events ?? [])
                .filter { $0.kind == .sleep && $0.endedAt != nil }
                .max { ($0.endedAt ?? .distantPast) < ($1.endedAt ?? .distantPast) }
        }?.endedAt
    }

    func delete(_ event: Event) {
        // The level is checked here as well as in the screens, so no side door (a widget,
        // a sheet opened another way) lets a helper or a viewer remove someone else's entry.
        guard canChange(event) else { return }
        // An entry already gone has nothing to keep: a second delete must not replace the Undo for the first.
        guard event.isLive else { return }
        if lastSaved?.events.contains(event) == true { lastSaved = nil }
        // A copy is kept on this phone for 30 days, so it can be brought back.
        let copy = DeletedEntry(event)
        if !isSample { RecentlyDeleted.shared.add(copy) }
        take(out: event)
        persistence.save()
        justDeleted = copy
    }

    /// Call after changing a child's details.
    /// Potty training on or off (Tom, 20 November 2026): from the child's card on Today, so moving between the
    /// nappy and the potty is one tap, not a trip to the child's settings. The card's last fact follows: Potty while
    /// training, Nappy otherwise, and so does the Lock Screen.
    func setPottyTraining(_ on: Bool, for child: Child) {
        guard child.pottyTraining != on else { return }
        child.pottyTraining = on
        saveChild()
    }

    func saveChild() {
        persistence.save()
    }

    /// Removes the child and the entries that were only theirs, for everyone.
    func delete(_ child: Child) {
        // Kept first, so a child deleted by mistake can be brought back from Backups.
        backUpQuietly(.beforeDeleteChild)
        for event in child.events ?? [] where (event.children ?? []).allSatisfy({ $0 == child }) {
            context.delete(event)
        }
        lastSaved = nil
        context.delete(child)
        persistence.save()
    }

    /// True when this phone has joined a family that someone else owns.
    var hasJoinedFamily: Bool {
        guard let shared = persistence.sharedStore else { return false }
        let request = NSFetchRequest<NSManagedObject>(entityName: "Family")
        return ((try? context.fetch(request)) ?? []).contains { $0.objectID.persistentStore == shared }
    }

    /// "Delete everything": every entry, child and family this person owns.
    /// A family they were invited to belongs to someone else and is left alone:
    /// deleting it here would delete it for its owner too.
    /// Returns true if nothing is left on this phone afterwards.
    @discardableResult
    func deleteEverything() -> Bool {
        backUpQuietly(.beforeDeleteEverything)
        lastSaved = nil
        let shared = persistence.sharedStore
        var left = false
        for name in ["Event", "Child", "Person", "Guide", "Family"] {
            let request = NSFetchRequest<NSManagedObject>(entityName: name)
            for object in (try? context.fetch(request)) ?? [] {
                if let shared, object.objectID.persistentStore == shared {
                    left = true
                } else {
                    context.delete(object)
                }
            }
        }
        persistence.save()
        // What this phone remembers about the family outside its entries goes too. Backups stay, and the
        // message before deleting says so.
        if !left { MedicineRules.forgetAll() } else if !isSample { MedicineRules.forgetPutAside() }
        if !isSample {
            let children = (try? context.fetch(NSFetchRequest<Child>(entityName: "Child"))) ?? []
            RecentlyDeleted.shared.keepOnly(children: Set(children.compactMap(\.id)))
        }
        return !left
    }

    /// Everything, as a plain CSV file the family can open anywhere.
    func exportCSV() -> URL? {
        let request = NSFetchRequest<Event>(entityName: "Event")
        request.predicate = NSPredicate(format: "kindRaw != %@", Event.removedKind)
        request.sortDescriptors = [NSSortDescriptor(key: "startedAt", ascending: true)]
        let events = (try? context.fetch(request)) ?? []
        let stamp = ISO8601DateFormatter()
        stamp.timeZone = .current // local time with its offset, not UTC
        func cell(_ text: String?) -> String {
            let value = text ?? ""
            return value.contains(where: { ",\"\n".contains($0) })
                ? "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
                : value
        }
        var lines = ["started,ended,child,activity,amount_ml,detail,note,dose,value,sticker,left_min,right_min,logged_by"]
        for event in events {
            let names = event.sortedChildren.map(\.displayName).joined(separator: " & ")
            lines.append([
                event.startedAt.map(stamp.string(from:)) ?? "",
                event.endedAt.map(stamp.string(from:)) ?? "",
                cell(names),
                event.kind.rawValue,
                event.amountML > 0 ? String(Int(event.amountML)) : "",
                cell(event.detail),
                cell(event.note),
                cell(event.dose),
                event.value > 0 ? String(event.value) : "",
                cell(event.sticker),
                event.leftSeconds > 0 ? String(Int((event.leftSeconds / 60).rounded())) : "",
                event.rightSeconds > 0 ? String(Int((event.rightSeconds / 60).rounded())) : "",
                cell(event.loggedBy),
            ].joined(separator: ","))
        }
        let day = Date.now.formatted(.iso8601.year().month().day())
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("puggle-export-\(day).csv")
        do {
            try lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }
}

// MARK: One family on screen

extension FamilyStore {
    /// Only the children of the family on screen. A phone that has joined someone's
    /// family can still hold its own; those are kept, but not shown alongside.
    func onScreen(_ children: some Sequence<Child>) -> [Child] {
        guard let family = existingFamily() else { return Array(children) }
        return children.filter { $0.family == family }
    }

    func onScreen(_ events: some Sequence<Event>) -> [Event] {
        guard let family = existingFamily() else { return Array(events) }
        return events.filter { $0.family == family }
    }

    /// Adds "in the family on screen" to a fetch.
    func scoped(_ predicate: NSPredicate?) -> NSPredicate? {
        guard let family = existingFamily() else { return predicate }
        let mine = NSPredicate(format: "family == %@", family)
        return predicate.map { NSCompoundPredicate(andPredicateWithSubpredicates: [$0, mine]) } ?? mine
    }
}

/// Listens to `NotificationCenter` for as long as it is held, and stops when it is let go, so a class kept to
/// the main thread needs no `deinit` of its own (which may run on any thread).
///
/// Unchecked: the token is set once and never read or changed, only handed back to `removeObserver`,
/// which may be called from any thread.
final class Watching: @unchecked Sendable {
    private let token: any NSObjectProtocol

    init(forName name: Notification.Name, object: Any?, queue: OperationQueue?, using block: @escaping @Sendable (Notification) -> Void) {
        token = NotificationCenter.default.addObserver(forName: name, object: object, queue: queue, using: block)
    }

    deinit { NotificationCenter.default.removeObserver(token) }
}
