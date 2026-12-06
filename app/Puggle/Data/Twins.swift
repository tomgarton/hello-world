import CoreData
import Foundation

// The same thing logged twice by two people (Tom, 6 December 2026): both parents change a nappy together and
// each writes it down, before either phone has heard from the other. Three things stop that leaving two entries:
//
//  1. Saving asks first when the child already has the same kind of entry within five minutes (the log sheet).
//  2. When someone else's entry arrives and this phone has one just like it, logged after theirs, this phone's
//     goes and theirs stays, now "by" both. See `mergeTwins`. Never a medicine or a vaccination: those are
//     both kept and flagged, as in 3, because two may really have been given.
//  3. Two that are close but not alike (a wet nappy and a dirty one at the same minute) are both kept, and
//     History says they may be the same, with a way to keep one. See `possiblePairs`.

extension Event {
    /// Kinds that happen at a moment. A sleep or a feed that runs for a while has its own overlap check.
    static let momentKinds: Set<EventKind> = [.nappy, .potty, .bottle, .solids, .medicine, .temperature, .vaccination, .weight, .care]

    /// Kinds that are never merged, however alike two entries are. Two parents who each gave the same medicine
    /// before their phones had synced look just like one dose written down twice, and merging would hide a
    /// double dose, the case where the record matters most (Tom, 6 December 2026). Both are kept, and History
    /// says they may be the same, so a person decides.
    static let neverMerged: Set<EventKind> = [.medicine, .vaccination]

    /// What the entry is about, where the kind alone does not say: which medicine, which vaccine, or which
    /// kind of looking after. Two entries about different things are never the same entry.
    var subject: String {
        switch kind {
        case .medicine, .vaccination, .care: (detail ?? "").trimmingCharacters(in: .whitespaces).lowercased()
        default: ""
        }
    }

    private var onlyChild: Child? {
        let all = children ?? []
        return all.count == 1 ? all.first : nil
    }

    private func gap(_ a: Date?, _ b: Date?) -> TimeInterval {
        guard let a, let b else { return .infinity }
        return abs(a.timeIntervalSince(b))
    }

    /// The same child, kind and subject, within `seconds` of each other, logged by two different people
    /// within `seconds` of each other too. The second half is what says neither had seen the other's.
    func isNear(_ other: Event, within seconds: TimeInterval = 5 * 60) -> Bool {
        guard self != other, isLive, other.isLive, !isBooked, !other.isBooked,
              kind == other.kind, Self.momentKinds.contains(kind), subject == other.subject,
              let child = onlyChild, child == other.onlyChild,
              let mine = loggedByID, let theirs = other.loggedByID, !mine.isEmpty, !theirs.isEmpty, mine != theirs,
              !mine.hasPrefix(FamilyStore.importPrefix), !theirs.hasPrefix(FamilyStore.importPrefix) else { return false }
        return gap(startedAt, other.startedAt) <= seconds && gap(createdAt, other.createdAt) <= seconds
    }

    /// Near, within two minutes, and alike in every detail: one entry written down twice.
    func isSame(as other: Event) -> Bool {
        func text(_ value: String?) -> String { (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        return isNear(other, within: 2 * 60)
            && text(detail) == text(other.detail) && text(dose) == text(other.dose) && text(note) == text(other.note)
            && text(sticker) == text(other.sticker) && amountML == other.amountML && value == other.value
    }
}

/// Two entries that may be one, as History shows them.
struct PossiblePair: Identifiable {
    let first: Event
    let second: Event
    var id: String { FamilyStore.pairKey(first, second) }
}

extension FamilyStore {
    private static let keptApartKey = "keptApartPairs"

    nonisolated static func pairKey(_ a: Event, _ b: Event) -> String {
        [a.id?.uuidString ?? "", b.id?.uuidString ?? ""].sorted().joined(separator: "|")
    }

    private var keptApart: Set<String> { Set(UserDefaults.standard.stringArray(forKey: Self.keptApartKey) ?? []) }

    /// Says these two are two entries, so History stops asking. Kept on this phone.
    func keepBoth(_ a: Event, _ b: Event) {
        var all = keptApart
        all.insert(Self.pairKey(a, b))
        // Only recent pairs are ever asked about, so the list need not grow for ever.
        UserDefaults.standard.set(Array(all.suffix(200)), forKey: Self.keptApartKey)
        objectWillChange.send()
    }

    /// An entry the child already has that this one would double: the same kind and subject within five minutes.
    /// For the question the log sheet asks before saving.
    func loggedAlready(_ kind: EventKind, subject: String = "", for child: Child, at time: Date) -> Event? {
        guard Event.momentKinds.contains(kind) else { return nil }
        let about = subject.trimmingCharacters(in: .whitespaces).lowercased()
        return (child.events ?? [])
            .filter { event in
                guard event.kind == kind, event.isLive, !event.isBooked, let at = event.startedAt else { return false }
                if [.medicine, .vaccination, .care].contains(kind), event.subject != about { return false }
                return abs(at.timeIntervalSince(time)) < 5 * 60
            }
            .max { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }
    }

    /// The question for the log sheet, in words: "Robin logged Nappy · Wet for Ollie at 08:36. Save another one?"
    func loggedTwiceQuestion(_ kind: EventKind, subject: String = "", for children: [Child], at time: Date) -> String? {
        for child in children {
            guard let last = loggedAlready(kind, subject: subject, for: child, at: time), let at = last.startedAt else { continue }
            let who = last.loggedByID == stampID ? "You" : ((last.loggedBy ?? "").isEmpty ? "Someone" : last.loggedBy!)
            return "\(who) logged \(last.summary) for \(child.displayName) at \(at.formatted(date: .omitted, time: .shortened)). Save another one?"
        }
        return nil
    }

    /// When someone else's entry arrives and this phone has one just like it, this phone's goes and theirs stays.
    ///
    /// Only the person who logged second does this, and only for an entry they made in the last day. That is
    /// what makes it safe: theirs arriving after mine was made means I had not seen it, so I was never asked
    /// "Logged twice?" and never chose to save both. The other phone sees the same pair the other way round
    /// (mine is the later one there) and leaves it alone, so two phones never each remove the other's. The one
    /// removed goes to Recently deleted on this phone, where it can be brought back; bringing it back does not
    /// set this off again, because it is then my own entry arriving, not someone else's.
    @discardableResult
    func mergeTwins(of ids: Set<UUID>, now: Date = .now) -> Int {
        guard !ids.isEmpty, role != .viewer else { return 0 }
        let me = stampID
        let request = NSFetchRequest<Event>(entityName: "Event")
        request.predicate = NSPredicate(format: "id IN %@", ids as CVarArg)
        var removed = 0
        for theirs in (try? context.fetch(request)) ?? [] {
            guard theirs.isLive, theirs.loggedByID != me, Event.momentKinds.contains(theirs.kind),
                  !Event.neverMerged.contains(theirs.kind),
                  let child = theirs.children?.first else { continue }
            let mine = (child.events ?? []).first { event in
                guard event.loggedByID == me, event.isSame(as: theirs),
                      let made = event.createdAt, let before = theirs.createdAt else { return false }
                return made >= before && now.timeIntervalSince(made) < 86400
            }
            guard let mine else { continue }
            if lastSaved?.events.contains(mine) == true { lastSaved = nil }
            if !isSample { RecentlyDeleted.shared.add(DeletedEntry(mine)) }
            take(out: mine)
            // Theirs now says both of us, where I may change it: a helper leaves a parent's entry as it is.
            if let name = author, canChange(theirs), let by = theirs.loggedBy, !by.isEmpty, !by.contains(name) {
                theirs.loggedBy = "\(by) and \(name)"
            }
            removed += 1
        }
        if removed > 0 { persistence.save() }
        return removed
    }

    /// Pairs among these entries that may be one entry written down twice and were not merged: close in time,
    /// by two people, but not alike. Only the last two days are looked at, and never for a viewer, who could
    /// do nothing about it.
    func possiblePairs(in events: [Event], now: Date = .now) -> [PossiblePair] {
        guard role != .viewer else { return [] }
        let recent = events.filter { event in
            guard Event.momentKinds.contains(event.kind), let at = event.startedAt else { return false }
            return now.timeIntervalSince(at) < 2 * 86400
        }
        let apart = keptApart
        var pairs: [PossiblePair] = []
        var taken = Set<NSManagedObjectID>()
        for (index, a) in recent.enumerated() where !taken.contains(a.objectID) {
            for b in recent[(index + 1)...] where !taken.contains(b.objectID) && a.isNear(b) {
                guard !apart.contains(Self.pairKey(a, b)), canChange(a) || canChange(b) else { continue }
                pairs.append(PossiblePair(first: a, second: b))
                taken.insert(a.objectID)
                taken.insert(b.objectID)
                break
            }
        }
        return pairs
    }
}
