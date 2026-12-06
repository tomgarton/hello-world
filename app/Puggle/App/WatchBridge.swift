import CoreData
import Foundation
import WatchConnectivity

/// The iPhone's side of the link to the Watch (see `WatchLink`). Sends the Watch the widgets' summary whenever it
/// is written, and saves what is tapped on the Watch through the same store, so it reaches the family as usual.
/// A tap can arrive with Puggle closed: the system opens it in the background to take it.
@MainActor
final class WatchBridge: NSObject {
    static let shared = WatchBridge()

    /// Starts listening. Called as the app starts, so a tap waiting on the Watch is taken straight away.
    func start() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// Sends the latest summary, if there is a Watch with Puggle on it to send it to.
    func send(_ snapshot: WidgetSnapshot) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled,
              let data = try? JSONEncoder().encode(snapshot) else { return }
        try? session.updateApplicationContext([WatchLink.snapshotKey: data])
    }

    /// Saves a tap from the Watch, and answers with the summary as it now is.
    fileprivate func handle(_ request: WatchLink.Request) -> Data? {
        let store = FamilyStore.live
        // A nappy or bottle can arrive twice: as a message whose answer was lost, then again from the queue.
        var taken = UserDefaults.standard.stringArray(forKey: "watchTapsTaken") ?? []
        guard !taken.contains(request.key) else { return try? JSONEncoder().encode(WidgetFeed.write(from: store)) }
        taken.append(request.key)
        UserDefaults.standard.set(Array(taken.suffix(60)), forKey: "watchTapsTaken")
        // A tap taken back before it arrived is not saved when it does.
        if let undone = request.undoneKey {
            let arrived = taken.contains(undone)
            UserDefaults.standard.set(Array((taken + [undone]).suffix(60)), forKey: "watchTapsTaken")
            if arrived, let action = request.undoing { takeBack(action, request: request, in: store) }
            LiveTimers.shared.sync(with: store)
            return try? JSONEncoder().encode(WidgetFeed.write(from: store))
        }
        store.refreshRole()
        let children = (try? store.context.fetch(NSFetchRequest<Child>(entityName: "Child"))) ?? []
        let child = children.first(where: { $0.id?.uuidString == request.childID })
        switch request.action {
        case .startSleep:
            // Started earlier on the Watch, but never before they last woke.
            if store.canLog, let child {
                let woke = store.latest(.sleep, for: child)?.endedAt ?? .distantPast
                store.startSleep(for: child, at: max(request.at, woke))
            }
        case .wokeUp: store.handleTimerAction(TimerActions.wokeUp, childID: request.childID)
        case .feedLeft, .feedRight:
            if store.canLog, let child { store.tapFeedSide(request.action == .feedLeft ? "Left" : "Right", for: child, at: request.at) }
        case .finishFeed: store.handleTimerAction(TimerActions.finishFeed, childID: request.childID)
        case .nappy, .bottle, .meal, .potty:
            guard store.canLog, let child else { break }
            switch request.action {
            case .nappy: store.logEach(.nappy, for: [child], at: request.at, detail: request.detail ?? "Wet")
            case .meal: store.logEach(.solids, for: [child], at: request.at)
            case .potty: store.logEach(.potty, for: [child], at: request.at, detail: request.detail ?? "Wee")
            default:
                let last = store.latest(.bottle, for: child)
                store.logEach(.bottle, for: [child], at: request.at, amountML: Double(request.ml ?? Int(last?.amountML ?? 0)),
                              detail: last?.detail ?? "Formula")
            }
        case .undo: break
        }
        LiveTimers.shared.sync(with: store)
        let snapshot = WidgetFeed.write(from: store)
        return try? JSONEncoder().encode(snapshot)
    }

    /// Undo on the Watch, a few seconds after a tap: puts back what that tap changed, and only that.
    private func takeBack(_ action: WatchLink.Request.Action, request: WatchLink.Request, in store: FamilyStore) {
        store.refreshRole()
        let children = (try? store.context.fetch(NSFetchRequest<Child>(entityName: "Child"))) ?? []
        guard store.canLog, let child = children.first(where: { $0.id?.uuidString == request.childID }) else { return }
        let near: (Date?, TimeInterval) -> Bool = { date, within in date.map { abs($0.timeIntervalSince(request.at)) <= within } ?? false }
        switch action {
        case .nappy, .bottle, .meal, .potty:
            let kind: EventKind = switch action { case .nappy: .nappy; case .bottle: .bottle; case .meal: .solids; default: .potty }
            if let entry = (child.events ?? []).first(where: { $0.kind == kind && near($0.startedAt, 1) }) { store.delete(entry) }
        case .startSleep:
            if let sleep = store.activeSleep(for: child), near(sleep.startedAt, 120) { store.cancelSleep(for: child) }
        case .wokeUp:
            // The iPhone ended it when it heard, a moment after the tap.
            if store.activeSleep(for: child) == nil, let sleep = store.latest(.sleep, for: child), near(sleep.endedAt, 120) {
                sleep.endedAt = nil
                store.persistence.save()
            }
        case .feedLeft, .feedRight:
            guard let feed = store.activeFeed(for: child) else { break }
            // The tap that started the feed gave it its time.
            if near(feed.startedAt, 1) {
                store.discardFeed(for: child)
            } else {
                // A side started or paused: tapped again, it is as it was.
                store.tapFeedSide(action == .feedLeft ? "Left" : "Right", for: child)
            }
        case .finishFeed:
            // The feed comes back, paused.
            if store.activeFeed(for: child) == nil, let feed = store.latest(.breastfeed, for: child), near(feed.endedAt, 120) {
                feed.endedAt = nil
                feed.detail = nil
                store.persistence.save()
            }
        case .undo: break
        }
    }
}

extension WatchBridge: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        // Once linked, the Watch gets the summary as it is now.
        Task { @MainActor in if !FamilyStore.live.isSample { WidgetFeed.write(from: FamilyStore.live) } }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        // A different Watch paired: listen to that one.
        session.activate()
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        // Marked unsafe only because WatchConnectivity does not declare the reply `Sendable`. It is handed over,
        // not shared: each path below calls it once, from one place, and a reply may be sent from any thread.
        nonisolated(unsafe) let reply = replyHandler
        guard let request = WatchLink.Request(message: message) else {
            // The Watch woke and asks how things are now.
            guard message[WatchLink.refreshKey] != nil else { reply([:]); return }
            Task { @MainActor in
                let data = FamilyStore.live.isSample ? nil : try? JSONEncoder().encode(WidgetFeed.write(from: FamilyStore.live))
                reply(data.map { [WatchLink.snapshotKey: $0] } ?? [:])
            }
            return
        }
        Task { @MainActor in
            let data = self.handle(request)
            reply(data.map { [WatchLink.snapshotKey: $0] } ?? [:])
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let request = WatchLink.Request(message: userInfo) else { return }
        Task { @MainActor in _ = self.handle(request) }
    }
}
