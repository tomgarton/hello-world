import CoreData
import Foundation

/// Saves what is tapped on the Watch, and takes a tap back on Undo (`WatchLink`).
///
/// What each tap did is kept by its key, so Undo puts back that and only that. Before, Undo looked at how things
/// were when it arrived, and testing found it could pause a feed after a side switch, delete a sleep a partner
/// had started, or miss a sleep started earlier on the Watch (7 December 2026).
@MainActor
struct WatchTaps {
    let store: FamilyStore
    var defaults: UserDefaults = .standard

    /// What one tap did.
    enum Effect: Codable, Equatable {
        case sleepStarted(at: Date)
        case sleepEnded(start: Date)
        /// Ended in its first minute, which leaves no entry (`handleTimerAction`).
        case sleepDropped(start: Date)
        case feedStarted(at: Date)
        /// The side a running feed was on before, nil for paused.
        case sideChanged(feed: Date, from: String?)
        case feedFinished(feed: Date)
        case entry(kind: String, at: Date)
    }

    private struct Kept: Codable {
        let key: String
        let effect: Effect
    }

    private static let takenKey = "watchTapsTaken"
    private static let effectsKey = "watchTapEffects"

    /// Saves a tap, or takes one back. A tap that arrives twice (as a message whose answer was lost, then again
    /// from the queue) is saved once.
    func take(_ request: WatchLink.Request) {
        var taken = defaults.stringArray(forKey: Self.takenKey) ?? []
        guard !taken.contains(request.key) else { return }
        taken.append(request.key)
        guard let undone = request.undoneKey else {
            defaults.set(Array(taken.suffix(60)), forKey: Self.takenKey)
            if let effect = save(request) { keep(effect, for: request.key) }
            return
        }
        // A tap taken back before it arrived is not saved when it does.
        let arrived = taken.contains(undone)
        taken.append(undone)
        defaults.set(Array(taken.suffix(60)), forKey: Self.takenKey)
        // A tap that changed nothing (a partner had already done it) has nothing to take back.
        if arrived, let effect = effect(of: undone) { takeBack(effect, childID: request.childID) }
    }

    // MARK: Saving

    private func save(_ request: WatchLink.Request) -> Effect? {
        store.refreshRole()
        guard store.canLog, let child = child(request.childID) else { return nil }
        switch request.action {
        case .startSleep:
            // Started earlier on the Watch, but never before they last woke.
            guard store.activeSleep(for: child) == nil else { return nil }
            let woke = store.latest(.sleep, for: child)?.endedAt ?? .distantPast
            store.startSleep(for: child, at: max(request.at, woke))
            return store.activeSleep(for: child)?.startedAt.map { .sleepStarted(at: $0) }
        case .wokeUp:
            guard let start = store.activeSleep(for: child)?.startedAt else { return nil }
            store.handleTimerAction(TimerActions.wokeUp, childID: request.childID)
            guard store.activeSleep(for: child) == nil else { return nil }
            return sleep(startingAt: start, in: child) == nil ? .sleepDropped(start: start) : .sleepEnded(start: start)
        case .feedLeft, .feedRight:
            let before = store.activeFeed(for: child)
            let from = before?.runningSide
            store.tapFeedSide(request.action == .feedLeft ? "Left" : "Right", for: child, at: request.at)
            guard let start = store.activeFeed(for: child)?.startedAt else { return nil }
            return before == nil ? .feedStarted(at: start) : .sideChanged(feed: start, from: from)
        case .finishFeed:
            guard let start = store.activeFeed(for: child)?.startedAt else { return nil }
            store.handleTimerAction(TimerActions.finishFeed, childID: request.childID)
            return store.activeFeed(for: child) == nil ? .feedFinished(feed: start) : nil
        case .nappy, .bottle, .meal, .potty:
            let kind: EventKind
            switch request.action {
            case .nappy:
                kind = .nappy
                store.logEach(.nappy, for: [child], at: request.at, detail: request.detail ?? "Wet")
            case .meal:
                kind = .solids
                store.logEach(.solids, for: [child], at: request.at)
            case .potty:
                kind = .potty
                store.logEach(.potty, for: [child], at: request.at, detail: request.detail ?? "Wee")
            default:
                kind = .bottle
                let last = store.latest(.bottle, for: child)
                store.logEach(.bottle, for: [child], at: request.at, amountML: Double(request.ml ?? Int(last?.amountML ?? 0)),
                              detail: last?.detail ?? "Formula")
            }
            return .entry(kind: kind.rawValue, at: request.at)
        case .remove:
            // One of today's entries, taken off the list on the Watch. It goes to Recently deleted as usual.
            let kinds: [EventKind] = switch request.detail {
            case "feed": [.bottle, .breastfeed]
            case "meal": [.solids]
            case "nappy": [.nappy]
            case "potty": [.potty]
            default: []
            }
            if let entry = (child.events ?? []).first(where: { kinds.contains($0.kind) && !$0.isRunningFeed && Self.near($0.startedAt, request.at) }) {
                store.delete(entry)
            }
            return nil
        case .undo:
            return nil
        }
    }

    // MARK: Taking back

    private func takeBack(_ effect: Effect, childID: String) {
        store.refreshRole()
        guard store.canLog, let child = child(childID) else { return }
        switch effect {
        case .sleepStarted(let at):
            if let sleep = store.activeSleep(for: child), Self.near(sleep.startedAt, at) { store.cancelSleep(for: child) }
        case .sleepEnded(let start):
            guard store.activeSleep(for: child) == nil, let sleep = sleep(startingAt: start, in: child), sleep.endedAt != nil else { return }
            sleep.endedAt = nil
            store.persistence.save()
        case .sleepDropped(let start):
            store.startSleep(for: child, at: start)
        case .feedStarted(let at):
            if let feed = store.activeFeed(for: child), Self.near(feed.startedAt, at) { store.discardFeed(for: child) }
        case .sideChanged(let start, let from):
            if let feed = store.activeFeed(for: child), Self.near(feed.startedAt, start) { store.setFeedSide(from, for: child) }
        case .feedFinished(let start):
            // The feed comes back, paused.
            guard store.activeFeed(for: child) == nil,
                  let feed = (child.events ?? []).first(where: { $0.kind == .breastfeed && $0.endedAt != nil && Self.near($0.startedAt, start) })
            else { return }
            feed.endedAt = nil
            feed.detail = nil
            store.persistence.save()
        case .entry(let kind, let at):
            if let entry = (child.events ?? []).first(where: { $0.kind.rawValue == kind && Self.near($0.startedAt, at) }) { store.delete(entry) }
        }
    }

    // MARK: Kept

    private func keep(_ effect: Effect, for key: String) {
        var kept = kept()
        kept.append(Kept(key: key, effect: effect))
        defaults.set(try? JSONEncoder().encode(Array(kept.suffix(40))), forKey: Self.effectsKey)
    }

    private func effect(of key: String) -> Effect? {
        kept().last { $0.key == key }?.effect
    }

    private func kept() -> [Kept] {
        defaults.data(forKey: Self.effectsKey).flatMap { try? JSONDecoder().decode([Kept].self, from: $0) } ?? []
    }

    // MARK: Finding

    private func child(_ id: String) -> Child? {
        let children = (try? store.context.fetch(NSFetchRequest<Child>(entityName: "Child"))) ?? []
        return children.first { $0.id?.uuidString == id }
    }

    private func sleep(startingAt start: Date, in child: Child) -> Event? {
        (child.events ?? []).first { $0.kind == .sleep && Self.near($0.startedAt, start) }
    }

    private static func near(_ date: Date?, _ other: Date) -> Bool {
        date.map { abs($0.timeIntervalSince(other)) <= 1 } ?? false
    }
}
