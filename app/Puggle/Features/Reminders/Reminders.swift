import CoreData
import SwiftUI
import UIKit
import UserNotifications

/// A reminder belongs to the person who set it, on their own phone, so it is kept
/// in this phone's settings and never synced. Nobody switches on a reminder for
/// anyone else. Wording states facts and never nags: nothing is "late" or "missed".
struct Reminder: Codable, Identifiable, Hashable {
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case feed, medicine, potty
        /// Looking after: set from the item's own page, not added from this list.
        case care
        var id: String { rawValue }

        var title: String {
            switch self {
            case .feed: "Time since a feed"
            case .medicine: "A regular medicine"
            case .potty: "Time to try the potty"
            case .care: "Looking after"
            }
        }

        /// The kinds added from the reminders list.
        static let addable: [Kind] = [.feed, .medicine, .potty]
    }

    var id = UUID()
    var kind: Kind
    /// The child's `id`, as a string.
    var childID: String
    var isOn = true
    /// Feed: hours after the last feed. Potty: hours between tries.
    var hours: Double = 3
    /// Medicine.
    var medicine = ""
    var dose = ""
    /// Medicine: times of day, in minutes after midnight.
    var times: [Int] = [8 * 60]
    /// Potty: only between these times, in minutes after midnight.
    var from = 8 * 60
    var until = 18 * 60
    /// Looking after: which item. Optional, so reminders saved before it existed still load.
    var careKey: String?
}

/// Keeps this phone's reminders, and keeps the notifications in step with them.
@MainActor
final class ReminderStore: ObservableObject {
    static let shared = ReminderStore()
    private static let key = "reminders"
    private static let prefix = "puggle.reminder."

    /// The reminders for the family on screen.
    var reminders: [Reminder] { tried ?? own }
    /// This person's own, the only ones kept and the only ones that send anything.
    @Published private var own: [Reminder] = []
    /// Ones tried out on the sample family: never kept, never sent, and gone on leaving. Before, the sample showed
    /// the real ones, and deleting one there deleted it for good (Tom, 5 December 2026: a separate list).
    /// Nil when the sample is off.
    @Published private var tried: [Reminder]?
    /// False when the person has said no to notifications for this app.
    @Published private(set) var allowed = true

    private var pending: Task<Void, Never>?

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let saved = try? JSONDecoder().decode([Reminder].self, from: data) {
            own = saved
        }
    }

    /// Called as the sample family comes on screen and as it goes.
    func showSample(_ on: Bool) { tried = on ? [] : nil }

    func save(_ reminder: Reminder) {
        var list = reminders
        if let index = list.firstIndex(where: { $0.id == reminder.id }) {
            list[index] = reminder
        } else {
            list.append(reminder)
        }
        keep(list)
    }

    func delete(_ reminder: Reminder) {
        keep(reminders.filter { $0.id != reminder.id })
    }

    private func keep(_ list: [Reminder]) {
        guard tried == nil else { tried = list; return }
        own = list
        if let data = try? JSONEncoder().encode(own) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
        reschedule(with: FamilyStore.live)
    }

    /// Asked only when a reminder is first switched on, with the reason shown on screen first.
    func askPermission() async -> Bool {
        // Nothing is sent for the sample family, so there is nothing to ask.
        guard tried == nil else { return true }
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            allowed = true
        case .notDetermined:
            allowed = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        default:
            allowed = false
        }
        return allowed
    }

    func checkPermission() async {
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        allowed = status != .denied
    }

    /// Soon after any change, so a run of saves only reschedules once.
    func reschedule(with store: FamilyStore) {
        guard !store.isSample else { return }
        pending?.cancel()
        pending = Task {
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            await schedule(with: store)
        }
    }

    private func schedule(with store: FamilyStore) async {
        let center = UNUserNotificationCenter.current()
        let ours = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(Self.prefix) }
        center.removePendingNotificationRequests(withIdentifiers: ours)
        let tins = Self.rowNoticesOn ? store.guides(.formula).filter { $0.table != nil } : []
        guard own.contains(where: \.isOn) || !tins.isEmpty else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }

        let request = NSFetchRequest<Child>(entityName: "Child")
        request.predicate = NSPredicate(format: "archived != YES")
        request.predicate = store.scoped(request.predicate)
        let children = (try? store.context.fetch(request)) ?? []
        scheduleRowNotices(tins, children: children, store: store)

        for reminder in own where reminder.isOn {
            guard let child = children.first(where: { $0.id?.uuidString == reminder.childID }) else { continue }
            let name = child.displayName
            switch reminder.kind {
            case .feed:
                let feeds = [store.latest(.bottle, for: child), store.latest(.breastfeed, for: child)].compactMap { $0?.startedAt }
                guard let last = feeds.max() else { continue }
                let at = last.addingTimeInterval(reminder.hours * 3600)
                guard at > .now else { continue }
                let hours = reminder.hours.formatted(.number.precision(.fractionLength(0...1)))
                add("\(reminder.id)", title: name, body: "\(hours) \(hours == "1" ? "hour" : "hours") since the last feed.",
                    trigger: UNTimeIntervalNotificationTrigger(timeInterval: at.timeIntervalSinceNow, repeats: false))
            case .medicine:
                let what = reminder.medicine.isEmpty ? "Medicine" : reminder.medicine
                let dose = reminder.dose.isEmpty ? "" : ", \(reminder.dose)"
                for (index, minutes) in reminder.times.enumerated() {
                    add("\(reminder.id).\(index)", title: "\(what) for \(name)",
                        body: "Set for \(Self.clock(minutes))\(dose).",
                        trigger: Self.daily(at: minutes))
                }
            case .potty:
                let step = max(Int(reminder.hours * 60), 30)
                var minutes = reminder.from
                var index = 0
                while minutes < reminder.until, index < 24 {
                    add("\(reminder.id).\(index)", title: "Potty for \(name)", body: "Time to try the potty.",
                        trigger: Self.daily(at: minutes))
                    minutes += step
                    index += 1
                }
            case .care:
                guard let item = store.careItem(reminder.careKey) else { continue }
                if let (at, body) = Self.careMoment(item, child: child, minutes: reminder.times.first ?? 18 * 60, store: store) {
                    add("\(reminder.id)", title: "\(item.name) for \(name)", body: body,
                        trigger: UNCalendarNotificationTrigger(
                            dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: at), repeats: false))
                }
            }
        }
    }

    /// When to remind about looking after, and what to say. A booked visit: the evening before. Anything else:
    /// on the day it has been the usual time since the last one, or the next evening if that has passed. Plain
    /// facts, never "overdue".
    static func careMoment(_ item: CareItem, child: Child, minutes: Int, store: FamilyStore, now: Date = .now) -> (Date, String)? {
        let calendar = Calendar.current
        func evening(of day: Date) -> Date? { calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day) }
        if item.appointment {
            guard let visit = store.booked(item.key, for: child), let at = visit.startedAt,
                  let before = calendar.date(byAdding: .day, value: -1, to: at), let when = evening(of: before), when > now else { return nil }
            return (when, "Booked for tomorrow at \(at.formatted(date: .omitted, time: .shortened)).")
        }
        guard let last = store.lastCare(item.key, for: child)?.startedAt, let gap = store.careGap(item, for: child), gap.days >= 1,
              var when = evening(of: last.addingTimeInterval(gap.days * 86_400)) else { return nil }
        if when <= now, let next = evening(of: calendar.date(byAdding: .day, value: 1, to: now) ?? now) { when = next }
        let since = CareLine.since(last, now: when).lowercased()
        return (when, "Last time was \(since).")
    }

    /// On unless switched off, and never in Just logging.
    static var rowNoticesOn: Bool {
        let defaults = UserDefaults.standard
        return (defaults.object(forKey: Setting.rowNotices) as? Bool ?? true) && !defaults.bool(forKey: Setting.justLog)
    }

    /// Once, at 09:00 two days before a child reaches a new row on a saved tin, for a child given
    /// formula in the last two weeks. It names the row, never the amount.
    private func scheduleRowNotices(_ tins: [Guide], children: [Child], store: FamilyStore, now: Date = .now) {
        let calendar = Calendar.current
        for child in children {
            guard let birth = child.birthDate else { continue }
            let recent = (child.events ?? []).contains { event in
                event.kind == .bottle && event.detail != "Breast milk" && (event.startedAt ?? .distantPast) > now.addingTimeInterval(-14 * 86_400)
            }
            guard recent else { continue }
            for tin in tins {
                guard let table = tin.table else { continue }
                for change in table.upcoming(birth: birth) {
                    let day = calendar.startOfDay(for: change.on)
                    guard let before = calendar.date(byAdding: .day, value: -2, to: day),
                          let at = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: before),
                          at > now, at < now.addingTimeInterval(120 * 86_400),
                          !RowNotices.seen(RowNotices.key(guide: tin, child: child, from: change.from)) else { continue }
                    let weekday = change.on.formatted(.dateTime.weekday(.wide))
                    add("row.\(RowNotices.key(guide: tin, child: child, from: change.from))",
                        title: "\(child.displayName) is \(change.from.words) on \(weekday)",
                        body: "The table on the \(tin.name ?? "formula") tin has a different row from \(change.from.words). Tap to see it.",
                        trigger: UNCalendarNotificationTrigger(
                            dateMatching: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: at), repeats: false))
                }
            }
        }
    }

    private func add(_ id: String, title: String, body: String, trigger: UNNotificationTrigger) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        // Quiet: a banner with no sound, so a reminder never wakes a sleeping baby.
        content.sound = nil
        content.interruptionLevel = .active
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: Self.prefix + id, content: content, trigger: trigger))
    }

    private static func daily(at minutes: Int) -> UNCalendarNotificationTrigger {
        UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: minutes / 60, minute: minutes % 60), repeats: true)
    }

    static func clock(_ minutes: Int) -> String {
        let date = Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        return date.formatted(date: .omitted, time: .shortened)
    }

    /// A regular medicine that is due: from an hour before its time until three hours after,
    /// unless a dose has been logged in that window. It goes quietly once logged.
    func due(for child: Child, in store: FamilyStore, now: Date = .now) -> String? {
        guard let id = child.id?.uuidString else { return nil }
        let start = Calendar.current.startOfDay(for: now)
        for reminder in reminders where reminder.isOn && reminder.kind == .medicine && reminder.childID == id {
            for minutes in reminder.times.sorted() {
                let at = start.addingTimeInterval(Double(minutes) * 60)
                guard now >= at.addingTimeInterval(-3600), now <= at.addingTimeInterval(3 * 3600) else { continue }
                let last = store.lastDose(of: reminder.medicine, for: child)?.startedAt ?? .distantPast
                if last < at.addingTimeInterval(-3600) {
                    let what = reminder.medicine.isEmpty ? "Medicine" : reminder.medicine
                    return "\(what) · \(Self.clock(minutes))"
                }
            }
        }
        return nil
    }
}

// MARK: - Settings

/// Reminders on this phone. Each person sets their own.
struct RemindersView: View {
    @EnvironmentObject private var store: FamilyStore
    @ObservedObject private var reminders = ReminderStore.shared
    @FetchRequest(sortDescriptors: [SortDescriptor(\Child.createdAt)],
                  predicate: NSPredicate(format: "archived != YES")) private var allChildren: FetchedResults<Child>
    private var children: [Child] { store.onScreen(allChildren) }
    @State private var editing: Reminder?
    @AppStorage(Setting.rowNotices) private var rowNotices = true
    @AppStorage(Setting.justLog) private var justLog = false

    var body: some View {
        List {
            if !reminders.allowed {
                Section {
                    Text("Notifications are off for this app, so reminders can't show.")
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }
                .listRowBackground(Palette.paper)
            }
            Section {
                if reminders.reminders.isEmpty {
                    Text("No reminders yet.")
                        .foregroundStyle(Palette.muted)
                }
                ForEach(reminders.reminders) { reminder in
                    Button { editing = reminder } label: { row(reminder) }
                        .buttonStyle(.plain)
                }
                .onDelete { offsets in
                    offsets.map { reminders.reminders[$0] }.forEach(reminders.delete)
                }
            } footer: {
                Text(store.isSample ? "Reminders for the sample family don't send anything." : "Reminders show on this iPhone only.")
            }
            .listRowBackground(Palette.paper)

            Section {
                Toggle("A new row on the tin", isOn: $rowNotices)
                    .onChange(of: rowNotices) { _, on in
                        if on { Task { _ = await reminders.askPermission() } }
                        reminders.reschedule(with: store)
                    }
            } footer: {
                Text(justLog ? "Off while Just logging is on." :
                     "Once, 2 days before a child reaches a new row on a tin you've read. It says the row changes, not how much to give.")
            }
            .listRowBackground(Palette.paper)
            .disabled(justLog)

            if let first = children.first {
                Section {
                    ForEach(Reminder.Kind.addable) { kind in
                        Button("Add: \(kind.title.lowercased())") {
                            editing = Reminder(kind: kind, childID: first.id?.uuidString ?? "")
                        }
                    }
                }
                .listRowBackground(Palette.paper)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.sand)
        .navigationTitle("Reminders")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { reminder in
            ReminderEditor(reminder: reminder, children: Array(children))
        }
        .task { await reminders.checkPermission() }
    }

    private func row(_ reminder: Reminder) -> some View {
        let name = children.first { $0.id?.uuidString == reminder.childID }?.displayName ?? "Child"
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(headline(reminder, name: name)).font(.body.weight(.medium))
                Text(detail(reminder)).font(.subheadline).foregroundStyle(Palette.muted)
            }
            Spacer()
            Toggle("On", isOn: Binding(get: { reminder.isOn }, set: { on in
                var changed = reminder
                changed.isOn = on
                Task {
                    if on { _ = await ReminderStore.shared.askPermission() }
                    ReminderStore.shared.save(changed)
                }
            }))
            .labelsHidden()
        }
        .contentShape(Rectangle())
    }

    private func headline(_ reminder: Reminder, name: String) -> String {
        switch reminder.kind {
        case .feed: "\(name): time since a feed"
        case .medicine: "\(name): \(reminder.medicine.isEmpty ? "medicine" : reminder.medicine)"
        case .potty: "\(name): time to try"
        case .care: "\(name): \(CareItem.name(forKey: reminder.careKey).lowercased())"
        }
    }

    private func detail(_ reminder: Reminder) -> String {
        let hours = reminder.hours.formatted(.number.precision(.fractionLength(0...1)))
        switch reminder.kind {
        case .feed: return "\(hours) hours after the last feed"
        case .medicine: return reminder.times.sorted().map(ReminderStore.clock).joined(separator: " · ")
        case .potty: return "Every \(hours) hours, \(ReminderStore.clock(reminder.from)) to \(ReminderStore.clock(reminder.until))"
        case .care: return "From Looking after on Today"
        }
    }
}

/// Add or change one reminder. Every number comes from the parent; the app suggests none.
private struct ReminderEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var reminder: Reminder
    /// As it opened, to know whether anything has been changed since.
    @State private var openedWith: Reminder
    @State private var confirmingClose = false
    let children: [Child]

    init(reminder: Reminder, children: [Child]) {
        _reminder = State(initialValue: reminder)
        _openedWith = State(initialValue: reminder)
        self.children = children
    }

    private var changed: Bool { reminder != openedWith }

    private func close() {
        if changed { confirmingClose = true } else { dismiss() }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Who", selection: $reminder.childID) {
                        ForEach(children) { child in
                            Text(child.displayName).tag(child.id?.uuidString ?? "")
                        }
                    }
                }
                .listRowBackground(Palette.paper)
                switch reminder.kind {
                case .feed: feedFields
                case .medicine: medicineFields
                case .potty: pottyFields
                case .care:
                    Section {
                        DatePicker("At", selection: timeBinding(0), displayedComponents: .hourAndMinute)
                    } footer: {
                        Text("How often is set on Today, under Looking after.")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .listRowBackground(Palette.paper)
            .background(Palette.sand)
            .navigationTitle(reminder.kind.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { close() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            if reminder.isOn { _ = await ReminderStore.shared.askPermission() }
                            ReminderStore.shared.save(reminder)
                            dismiss()
                        }
                    }
                    .disabled(reminder.kind == .medicine && reminder.medicine.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .measuredListForSheet()
            .closeWithoutSaving($confirmingClose, editing: !isNew) { dismiss() }
        }
        .foregroundStyle(Palette.ink)
        .fittedSheet()
        .askBeforeClosing(changed) { close() }
    }

    private var isNew: Bool { !ReminderStore.shared.reminders.contains { $0.id == reminder.id } }

    private var hoursStepper: some View {
        Stepper("Every \(reminder.hours.formatted(.number.precision(.fractionLength(0...1)))) hours",
                value: $reminder.hours, in: 0.5...12, step: 0.5)
    }

    @ViewBuilder private var feedFields: some View {
        Section {
            Stepper("\(reminder.hours.formatted(.number.precision(.fractionLength(0...1)))) hours after a feed",
                    value: $reminder.hours, in: 0.5...12, step: 0.5)
        }
        .listRowBackground(Palette.paper)
        Section {
        } footer: {
            Text("Counted from the last feed anyone logged. The app never suggests a time.")
        }
    }

    @ViewBuilder private var medicineFields: some View {
        Section {
            TextField("Which medicine?", text: $reminder.medicine).spokenName("Medicine", typed: reminder.medicine).typingRow()
            TextField("Dose, as on the label or as prescribed", text: $reminder.dose).spokenName("Dose", typed: reminder.dose).typingRow()
        }
        .listRowBackground(Palette.paper)
        Section {
            ForEach(reminder.times.indices, id: \.self) { index in
                DatePicker("Time \(index + 1)", selection: timeBinding(index), displayedComponents: .hourAndMinute)
            }
            .onDelete { reminder.times.remove(atOffsets: $0) }
            Button("Add a time") { reminder.times.append(min((reminder.times.last ?? 480) + 240, 23 * 60)) }
        } footer: {
            Text("Shows as due on Today from an hour before, and goes once a dose is logged.")
        }
        .listRowBackground(Palette.paper)
    }

    @ViewBuilder private var pottyFields: some View {
        Section {
            hoursStepper
            DatePicker("From", selection: minutes(\.from), displayedComponents: .hourAndMinute)
            DatePicker("Until", selection: minutes(\.until), displayedComponents: .hourAndMinute)
        } footer: {
            Text("Sends \"Time to try the potty\" between these times.")
        }
        .listRowBackground(Palette.paper)
    }

    private func date(_ minutes: Int) -> Date {
        Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
    }

    private func minutesOf(_ date: Date) -> Int {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    private func timeBinding(_ index: Int) -> Binding<Date> {
        Binding(get: { date(reminder.times[index]) }, set: { reminder.times[index] = minutesOf($0) })
    }

    private func minutes(_ key: WritableKeyPath<Reminder, Int>) -> Binding<Date> {
        Binding(get: { date(reminder[keyPath: key]) }, set: { reminder[keyPath: key] = minutesOf($0) })
    }
}
