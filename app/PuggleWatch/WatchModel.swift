import Foundation
import SwiftUI
import WatchConnectivity
import WatchKit
import WidgetKit

/// The Watch's side of the link to the iPhone (see `WatchLink`). Holds the latest summary the iPhone sent,
/// kept between launches so the app opens on something, and sends taps back.
@MainActor
final class WatchModel: NSObject, ObservableObject {
    static let shared = WatchModel()

    @Published private(set) var snapshot: WidgetSnapshot?
    /// Said for a moment after a tap that could not reach the iPhone.
    @Published var trouble: String?
    /// The last tap, which can be taken back for a few seconds (Tom, 27 November 2026).
    @Published private(set) var undoable: Undoable?

    struct Undoable: Identifiable {
        let id = UUID()
        let request: WatchLink.Request
        /// "Wet nappy saved", "Sleep started".
        let words: String
        /// How things were before it, to go back to at once.
        let before: WidgetSnapshot?
        /// For something logged, what the tick says: "Wet nappy", and under it whose and when.
        var title = ""
        var who = ""
    }

    /// The last sleep or feed started or stopped for each child. In the scroll of actions the main button takes
    /// it back for a minute: "Cancel sleep", "Resume sleep", "Cancel feed", "Resume feed" (Tom, 7 December 2026).
    @Published private(set) var recent: [String: Undoable] = [:]
    static let takeBackSeconds = 60.0
    /// True for two seconds after a sleep or feed changes, so a double tap made twice is taken once.
    @Published private(set) var settling = false

    /// The tap the main button can still take back for this child, if it was one of these.
    func recent(_ childID: String, _ actions: WatchLink.Request.Action...) -> Undoable? {
        recent[childID].flatMap { actions.contains($0.request.action) ? $0 : nil }
    }

    /// Takes back a sleep or feed tap from the last minute.
    func takeBack(_ last: Undoable) {
        recent[last.request.childID] = nil
        if undoable?.id == last.id { undoable = nil }
        WKInterfaceDevice.current().play(.directionDown)
        // Only that child goes back to how they were: a minute on, the rest may have moved.
        if let before = last.before?.children.first(where: { $0.id == last.request.childID }), var now = snapshot,
           let index = now.children.firstIndex(where: { $0.id == before.id }) {
            now.children[index] = before
            settle(&now)
            snapshot = now
            now.save()
            WidgetCenter.shared.reloadAllTimelines()
        }
        settleDown()
        guard !Self.previewing else { return }
        if let index = held.firstIndex(where: { $0.key == last.request.key }) {
            held.remove(at: index)
            return
        }
        deliver(last.request.undo)
    }

    private func settleDown() {
        settling = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            self.settling = false
        }
    }

    /// Takes one of today's entries off the list. The iPhone moves it to Recently deleted.
    func remove(_ mark: WidgetSnapshot.Mark, childID: String) {
        let request = WatchLink.Request(action: .remove, childID: childID, at: mark.at, detail: mark.kind)
        apply(request)
        WKInterfaceDevice.current().play(.success)
        guard !Self.previewing else { return }
        deliver(request)
    }

    /// How long Undo stays after a timer's tap, and how long the tick stays after something is logged.
    static let undoSeconds = 6.0
    static let tickSeconds = 3.0

    /// Closes the tick early: a tap anywhere on it.
    func closeUndo() { undoable = nil }

    /// For screenshots and the simulator: "-preview 1" shows the sample family.
    static let previewing = UserDefaults.standard.bool(forKey: "preview")
    private static let keptKey = "snapshot"

    override init() {
        super.init()
        if Self.previewing {
            snapshot = WatchModel.sample
            // For checking: "-previewUndo 1" shows Undo, and leaves it up.
            if UserDefaults.standard.bool(forKey: "previewUndo"), let first = snapshot?.children.first {
                undoable = Undoable(request: WatchLink.Request(action: .nappy, childID: first.id, detail: "Wet"), words: "Wet nappy saved", before: snapshot,
                                    title: "Wet nappy", who: first.name)
            }
            // For checking: "-previewDo startSleep" makes that tap for the child showing, a moment after launch.
            if let action = UserDefaults.standard.string(forKey: "previewDo").flatMap(WatchLink.Request.Action.init(rawValue:)),
               let children = snapshot?.children {
                let index = UserDefaults.standard.integer(forKey: "previewChild")
                let child = children.indices.contains(index) ? children[index] : children[0]
                Task {
                    try? await Task.sleep(for: .seconds(1.5))
                    self.send(WatchLink.Request(action: action, childID: child.id, detail: action == .nappy ? "Wet" : nil))
                }
            }
            return
        }
        if let data = UserDefaults.standard.data(forKey: Self.keptKey) {
            if var kept = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) {
                settle(&kept)
                snapshot = kept
            }
        }
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
    }

    /// Ollie and Bea, as in the app's sample family: Ollie awake, Bea asleep.
    static var sample: WidgetSnapshot {
        var preview = WidgetSnapshot.preview
        if UserDefaults.standard.string(forKey: "previewFeed") == "1" {
            preview.children[0].feedingSince = Date.now.addingTimeInterval(-9 * 60)
            preview.children[0].feedSide = "Left"
        }
        preview.children[0].breastfeeds = true
        preview.children[0].usesBottle = true
        if preview.children[0].feedingSince != nil {
            preview.children[0].feedBanked = 0
            preview.children[0].feedSideSince = preview.children[0].feedingSince
        }
        preview.children[0].lastBottleML = 150
        preview.children[0].lastFeedSide = "Left"
        // Bea is 2½: past milk, eating meals and training on the potty. "-previewAwake 1" has her awake.
        preview.children[1].usesMilk = false
        preview.children[1].usesSolids = true
        preview.children[1].pottyTraining = true
        preview.children[1].lastSolids = Date.now.addingTimeInterval(-150 * 60)
        preview.children[1].lastPotty = Date.now.addingTimeInterval(-55 * 60)
        if UserDefaults.standard.bool(forKey: "previewAwake") {
            preview.children[1].asleepSince = nil
            preview.children[1].lastWoke = Date.now.addingTimeInterval(-35 * 60)
        }
        for index in preview.children.indices { DayFigures.fillSample(&preview.children[index]) }
        return preview
    }

    /// Takes a summary from the iPhone. Nappies and bottles tapped here that it does not have yet are put
    /// back on top, so one waiting to be delivered does not vanish and get logged twice.
    fileprivate func take(_ data: Data) {
        guard var fresh = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else { return }
        UserDefaults.standard.set(data, forKey: Self.keptKey)
        settle(&fresh)
        snapshot = fresh
        // For the watch-face shortcuts, which read it from the shared App Group.
        fresh.save()
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Nappies and bottles tapped here that the iPhone has not answered for, kept between launches.
    private var waiting: [WatchLink.Request] = {
        guard let data = UserDefaults.standard.data(forKey: "waiting") else { return [] }
        return (try? JSONDecoder().decode([WatchLink.Request].self, from: data)) ?? []
    }() {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(waiting), forKey: "waiting") }
    }

    /// Drops what the summary now has (or what is two days old), and applies the rest to it.
    private func settle(_ fresh: inout WidgetSnapshot) {
        let cutoff = Date.now.addingTimeInterval(-2 * 86400)
        let children = fresh.children
        let still = waiting.filter { request in
            guard request.at > cutoff, let child = children.first(where: { $0.id == request.childID }) else { return false }
            return !child.has(request)
        }
        if still.count != waiting.count { waiting = still }
        for request in still {
            if let index = fresh.children.firstIndex(where: { $0.id == request.childID }) {
                fresh.children[index].apply(request, ounces: fresh.ounces == true)
            }
        }
    }

    /// Timer taps held for a moment while the link to the iPhone comes up: just after the app opens or the
    /// wrist is raised it is not there yet, and the tap used to be lost or refused.
    private var held: [WatchLink.Request] = []
    private static let patience = 4.0

    /// Sends a tap. What it does shows at once; the iPhone's answer then puts everything right.
    func send(_ request: WatchLink.Request) {
        let pausing = (request.action == .feedLeft && child(request)?.feedSide == "Left")
            || (request.action == .feedRight && child(request)?.feedSide == "Right")
        let before = snapshot
        apply(request)
        // One tick a tap: a start, a stop, a pause, or saved.
        let tick: WKHapticType = switch request.action {
        case .wokeUp, .finishFeed: .stop
        case .nappy, .bottle, .meal, .potty: .success
        default: pausing ? .click : .start
        }
        WKInterfaceDevice.current().play(tick)
        offerUndo(request, pausing: pausing, before: before)
        guard !Self.previewing else { return }
        deliver(request)
    }

    /// Takes back the last tap, while Undo is showing.
    func undo() {
        guard let last = undoable else { return }
        undoable = nil
        WKInterfaceDevice.current().play(.directionDown)
        let request = last.request
        waiting.removeAll { $0.key == request.key }
        if var before = last.before {
            settle(&before)
            snapshot = before
            before.save()
            WidgetCenter.shared.reloadAllTimelines()
        }
        guard !Self.previewing else { return }
        // A timer still waiting for the link never went: nothing to take back.
        if let index = held.firstIndex(where: { $0.key == request.key }) {
            held.remove(at: index)
            return
        }
        deliver(request.undo)
    }

    private func offerUndo(_ request: WatchLink.Request, pausing: Bool, before: WidgetSnapshot?) {
        let words: String = switch request.action {
        case .startSleep: "Sleep started"
        case .wokeUp: "Sleep ended"
        case .feedLeft, .feedRight:
            child(request)?.feedingSince == before?.children.first(where: { $0.id == request.childID })?.feedingSince
                ? (pausing ? "Feed paused" : "Side changed") : "Feed started"
        case .finishFeed: "Feed stopped"
        case .nappy: "\(request.detail ?? "") \(Terms.nappyLower) saved".trimmingCharacters(in: .whitespaces).capitalizedFirst
        case .bottle: "Bottle saved"
        case .meal: "Meal saved"
        case .potty: "\(request.detail ?? "Potty") saved"
        case .undo, .remove: ""
        }
        // On the tick: what was logged without "saved", and a bottle with its amount.
        let title = request.action == .bottle
            ? (request.ml.map { "Bottle, \(WidgetSnapshot.volume($0, ounces: snapshot?.ounces == true))" } ?? "Bottle")
            : words.replacingOccurrences(of: " saved", with: "")
        let offer = Undoable(request: request, words: words, before: before, title: title, who: child(request)?.name ?? "")
        undoable = offer
        if !request.action.isEntry {
            // A side changed or paused is put right by tapping the side again.
            let kept = request.action == .startSleep || request.action == .wokeUp || request.action == .finishFeed || words == "Feed started"
            recent[request.childID] = kept ? offer : nil
            settleDown()
            if kept {
                Task {
                    try? await Task.sleep(for: .seconds(Self.takeBackSeconds))
                    if self.recent[request.childID]?.id == offer.id { self.recent[request.childID] = nil }
                }
            }
        }
        Task {
            try? await Task.sleep(for: .seconds(request.action.isEntry ? Self.tickSeconds : Self.undoSeconds))
            if self.undoable?.id == offer.id { self.undoable = nil }
        }
    }

    // Every answer from the iPhone comes back on a thread of WatchConnectivity's own. Without `@Sendable` on its
    // handlers, Swift 6 takes them for main-thread code, as this class is, and stops the app the moment one is
    // called: the Watch app closed as it opened, once the iPhone answered (Tom, 22 December 2026).
    private func deliver(_ request: WatchLink.Request) {
        let session = WCSession.default
        if !request.needsReply {
            if request.action != .undo { waiting.append(request) }
            if session.activationState == .activated, session.isReachable {
                session.sendMessage(request.message, replyHandler: { @Sendable reply in
                    if let data = reply[WatchLink.snapshotKey] as? Data { Task { @MainActor in self.take(data) } }
                }, errorHandler: { @Sendable _ in
                    // The iPhone saves a tap once, so sending it again by the queue is safe.
                    WCSession.default.transferUserInfo(request.message)
                })
            } else {
                session.transferUserInfo(request.message)
            }
        } else if session.activationState == .activated, session.isReachable {
            message(request)
        } else {
            if session.activationState != .activated { session.activate() }
            held.append(request)
            Task {
                try? await Task.sleep(for: .seconds(Self.patience))
                guard let index = self.held.firstIndex(where: { $0.key == request.key }) else { return }
                self.held.remove(at: index)
                self.failed(request)
            }
        }
    }

    private func child(_ request: WatchLink.Request) -> WidgetSnapshot.Child? {
        snapshot?.children.first { $0.id == request.childID }
    }

    private func message(_ request: WatchLink.Request) {
        WCSession.default.sendMessage(request.message, replyHandler: { @Sendable reply in
            if let data = reply[WatchLink.snapshotKey] as? Data { Task { @MainActor in self.take(data) } }
        }, errorHandler: { @Sendable _ in
            Task { @MainActor in self.failed(request) }
        })
    }

    /// The link is up: send what was held, and ask how things are now.
    fileprivate func linked() {
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable else { return }
        let ready = held
        held = []
        ready.forEach(message)
        if ready.isEmpty { refresh() }
    }

    private var lastAsked = Date.distantPast

    /// Asks the iPhone for the summary as it is now. Called as the app comes to the front, since the iPhone
    /// only sends one when something is logged: after midnight, or with a guess gone by, the Watch was behind.
    func refresh() {
        guard !Self.previewing, WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable, Date.now.timeIntervalSince(lastAsked) > 20 else { return }
        lastAsked = .now
        session.sendMessage([WatchLink.refreshKey: true], replyHandler: { @Sendable reply in
            if let data = reply[WatchLink.snapshotKey] as? Data { Task { @MainActor in self.take(data) } }
        }, errorHandler: { @Sendable _ in })
    }

    /// A timer needs the iPhone now, so one that could not reach it is put back, and says so.
    private func failed(_ request: WatchLink.Request) {
        if let data = UserDefaults.standard.data(forKey: Self.keptKey) { take(data) }
        // Nothing was saved, so there is nothing to take back.
        undoable = nil
        recent[request.childID] = nil
        trouble = "Can't reach your iPhone"
        WKInterfaceDevice.current().play(.failure)
    }

    /// The tap's effect on the summary, shown before the iPhone answers.
    private func apply(_ request: WatchLink.Request) {
        guard var snapshot, let index = snapshot.children.firstIndex(where: { $0.id == request.childID }) else { return }
        snapshot.children[index].apply(request, ounces: snapshot.ounces == true)
        self.snapshot = snapshot
        snapshot.save()
        WidgetCenter.shared.reloadAllTimelines()
    }
}

extension WatchModel: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        let data = session.receivedApplicationContext[WatchLink.snapshotKey] as? Data
        Task { @MainActor in
            if let data { self.take(data) }
            self.linked()
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in self.linked() }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let data = applicationContext[WatchLink.snapshotKey] as? Data else { return }
        Task { @MainActor in self.take(data) }
    }
}

private extension String {
    /// "wet nappy saved" to "Wet nappy saved".
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
