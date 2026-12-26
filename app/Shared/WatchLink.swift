import Foundation

/// What passes between the iPhone and the Watch (Tom, 20 November 2026).
///
/// The Watch keeps no database of its own. The iPhone sends it the same summary the widgets read
/// (`WidgetSnapshot`), whenever something changes, and the Watch sends back what was tapped. The iPhone
/// saves it the usual way, so the rest of the family sees it through iCloud as if it had been logged there.
enum WatchLink {
    /// The key the summary travels under, as JSON.
    static let snapshotKey = "snapshot"

    /// The key the Watch asks for a fresh summary under, when it wakes.
    static let refreshKey = "refresh"

    /// Something tapped on the Watch, for one child.
    struct Request: Codable {
        enum Action: String, Codable {
            // The same as the Lock Screen buttons (`TimerActions`), so the iPhone handles them the same way.
            case startSleep, wokeUp, feedLeft, feedRight, finishFeed
            // Logged at the moment they were tapped, even if the iPhone hears of them later.
            case nappy, bottle
            // For a child past milk and nappies (27 November 2026): a meal, and a potty trip.
            case meal, potty
            /// Takes back the tap whose action is `detail` and whose time is `at`, a moment after it was made.
            case undo
            /// Removes one of today's entries from the list on the Watch (7 December 2026): its kind is `detail`
            /// ("feed", "meal", "nappy" or "potty", as the day's marks are named) and its time is `at`.
            case remove

            /// What is logged at a moment and can wait to be delivered, rather than a timer.
            var isEntry: Bool { [.nappy, .bottle, .meal, .potty].contains(self) }
        }

        var action: Action
        var childID: String
        /// When it happened: when it was tapped, or an earlier time chosen on the Watch.
        var at: Date = .now
        /// A nappy's kind ("Wet", "Dirty" or "Both"), a potty trip's ("Wee", "Poo", "Tried" or "Accident"),
        /// or for an undo, the action taken back.
        var detail: String?
        /// A bottle's amount, in millilitres.
        var ml: Int?
        /// Made fresh for each tap, so two alike at the same chosen time are still two. Nil from an older Watch.
        var id: String?
        /// For an undo, the key of the tap it takes back.
        var undoes: String?

        /// Timers only make sense at the moment they are tapped, so they need the iPhone there and then.
        /// A nappy or a bottle can wait to be delivered.
        var needsReply: Bool {
            if action == .undo { return !(undoing?.isEntry ?? true) }
            return !action.isEntry && action != .remove
        }

        /// For an undo, what is taken back.
        var undoing: Action? { action == .undo ? detail.flatMap(Action.init(rawValue:)) : nil }

        /// Tells one tap from another, so one delivered twice is saved once.
        var key: String { "\(action.rawValue)-\(childID)-\(id ?? String(at.timeIntervalSinceReferenceDate))" }

        var message: [String: Any] {
            (try? JSONEncoder().encode(self)).map { ["request": $0] } ?? [:]
        }

        init(action: Action, childID: String, at: Date = .now, detail: String? = nil, ml: Int? = nil) {
            self.action = action
            self.childID = childID
            self.at = at
            self.detail = detail
            self.ml = ml
            id = UUID().uuidString
        }

        /// Takes this one back. It carries the same time, so the iPhone can find what it saved.
        var undo: Request {
            var undo = Request(action: .undo, childID: childID, at: at, detail: action.rawValue)
            undo.undoes = key
            return undo
        }

        /// The key of the tap an undo takes back.
        var undoneKey: String? { undoes ?? undoing.map { "\($0.rawValue)-\(childID)-\(at.timeIntervalSinceReferenceDate)" } }

        init?(message: [String: Any]) {
            guard let data = message["request"] as? Data,
                  let request = try? JSONDecoder().decode(Request.self, from: data) else { return nil }
            self = request
        }
    }
}

extension WidgetSnapshot.Child {
    /// A tap's effect on the summary, shown on the Watch before the iPhone answers: the facts on Now, and
    /// the day strip, the marks and the guesses on the other pages.
    mutating func apply(_ request: WatchLink.Request, ounces: Bool = false) {
        let now = request.at
        func mark(_ kind: String, _ at: Date) {
            guard marksToday != nil else { return }
            marksToday?.append(WidgetSnapshot.Mark(kind: kind, at: at))
            marksToday?.sort { $0.at < $1.at }
        }
        switch request.action {
        case .startSleep:
            guard asleepSince == nil else { return }
            asleepSince = now
            if sleepsToday != nil {
                let next = ((sleepsToday ?? []).map(\.sleep).max() ?? -1) + 1
                sleepsToday?.append(WidgetSnapshot.Stretch(start: now, end: nil, sleep: next))
            }
            // The guess was for a sleep that has now started. The iPhone sends the next one.
            coming?.removeAll { $0.kind == "sleep" }
        case .wokeUp:
            asleepSince = nil
            lastWoke = now
            if let open = sleepsToday?.lastIndex(where: { $0.end == nil }) { sleepsToday?[open].end = now }
        case .feedLeft, .feedRight:
            let side = request.action == .feedLeft ? "Left" : "Right"
            // A summary from an older Puggle has no fed time: leave it so, and the counter runs from the start.
            let counted = feedingSince == nil || feedBanked != nil
            if feedingSince == nil {
                feedingSince = now
                mark("feed", now)
                coming?.removeAll { $0.kind == "feed" }
            }
            if counted {
                feedBanked = (feedBanked ?? 0) + (feedSideSince.map { max(now.timeIntervalSince($0), 0) } ?? 0)
                feedSideSince = feedSide == side ? nil : now
            }
            feedSide = feedSide == side ? nil : side
        case .finishFeed:
            if let start = feedingSince { lastFeed = start; lastFeedText = "Breastfeed" }
            feedingSince = nil; feedSide = nil; feedBanked = nil; feedSideSince = nil
        case .nappy:
            lastNappy = max(lastNappy ?? now, now)
            mark("nappy", now)
            coming?.removeAll { $0.kind == "nappy" }
        case .bottle:
            if now >= lastFeed ?? now {
                lastFeed = now
                lastFeedText = request.ml.map { "Bottle · \(WidgetSnapshot.volume($0, ounces: ounces))" } ?? "Bottle"
                lastBottleML = request.ml
            }
            mark("feed", now)
            coming?.removeAll { $0.kind == "feed" }
        case .meal:
            lastSolids = max(lastSolids ?? now, now)
            mark("meal", now)
        case .potty:
            lastPotty = max(lastPotty ?? now, now)
            mark("potty", now)
        case .remove:
            marksToday?.removeAll { $0.kind == request.detail && abs($0.at.timeIntervalSince(now)) < 1 }
        case .undo:
            // Put right by the summary kept from the iPhone (`WatchModel.undo`).
            break
        }
    }

    /// Whether a summary from the iPhone already has this nappy or bottle in it.
    func has(_ request: WatchLink.Request) -> Bool {
        switch request.action {
        case .nappy: (marksToday ?? []).contains { $0.kind == "nappy" && abs($0.at.timeIntervalSince(request.at)) < 1 }
            || (lastNappy.map { abs($0.timeIntervalSince(request.at)) < 1 } ?? false)
        case .bottle: (marksToday ?? []).contains { $0.kind == "feed" && abs($0.at.timeIntervalSince(request.at)) < 1 }
            || (lastFeed.map { abs($0.timeIntervalSince(request.at)) < 1 } ?? false)
        case .meal: (marksToday ?? []).contains { $0.kind == "meal" && abs($0.at.timeIntervalSince(request.at)) < 1 }
            || (lastSolids.map { abs($0.timeIntervalSince(request.at)) < 1 } ?? false)
        case .potty: (marksToday ?? []).contains { $0.kind == "potty" && abs($0.at.timeIntervalSince(request.at)) < 1 }
            || (lastPotty.map { abs($0.timeIntervalSince(request.at)) < 1 } ?? false)
        case .remove: !(marksToday ?? []).contains { $0.kind == request.detail && abs($0.at.timeIntervalSince(request.at)) < 1 }
        default: true
        }
    }
}
