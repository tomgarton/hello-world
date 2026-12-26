import Foundation

/// One page of a child's scroll of actions on the Watch (`ScrollChild`). Shared only so that the tests can reach it.
enum Stop: String, Hashable {
    case feeding, asleep, sleep, feed, bottle, meal, nappy, potty
    /// What is due next, one turn above the first action (`NextTrial`).
    case next

    /// A running feed, then a running sleep, then what can be started or logged, Start sleep always first.
    static func all(for child: WidgetSnapshot.Child) -> [Stop] {
        var stops: [Stop] = []
        if child.feedingSince != nil { stops.append(.feeding) }
        if child.asleepSince != nil { stops.append(.asleep) } else { stops.append(.sleep) }
        if child.breastfeeds == true, child.feedingSince == nil { stops.append(.feed) }
        // As on the pages: a meal for a child past milk, a bottle for one on it; the potty while training.
        if child.usesMilk == false {
            if child.usesSolids != false { stops.append(.meal) }
        } else if child.usesBottle ?? true {
            stops.append(.bottle)
        }
        if child.pottyTraining == true { stops.append(.potty) } else if child.usesNappies { stops.append(.nappy) }
        return stops
    }

    /// Where a stop goes when its state changes: Start sleep becomes Asleep, and back.
    var twin: Stop? {
        switch self {
        case .sleep: .asleep
        case .asleep: .sleep
        case .feed: .feeding
        case .feeding: .feed
        default: nil
        }
    }

    /// The kind of today's marks its list shows.
    var mark: String? {
        switch self {
        case .feed, .feeding, .bottle: "feed"
        case .meal: "meal"
        case .nappy: "nappy"
        case .potty: "potty"
        default: nil
        }
    }

    /// The page of another child's that goes with this one, for swiping across and staying put: the same one if
    /// they have it, else the one that does its job (a meal for a bottle, the potty for a nappy, Asleep for
    /// Start sleep). Nil when nothing of theirs does.
    func nearest(in stops: [Stop]) -> Stop? {
        let wanted: [Stop] = switch self {
        case .next: [.next]
        case .sleep: [.sleep, .asleep]
        case .asleep: [.asleep, .sleep]
        case .feed: [.feed, .feeding, .bottle, .meal]
        case .feeding: [.feeding, .feed, .bottle, .meal]
        case .bottle: [.bottle, .feed, .feeding, .meal]
        case .meal: [.meal, .bottle, .feed, .feeding]
        case .nappy: [.nappy, .potty]
        case .potty: [.potty, .nappy]
        }
        return wanted.first(where: stops.contains)
    }
}
