import CoreData
import SwiftUI

/// Today since 8 December 2026 (Tom: "Lets just build it, we don't need it as a trial, but keep the old layouts
/// just in case"): Looking after is in each child's card as chips, what comes next sits under the child's name,
/// and touching and holding a tile or a chip opens a short menu of things that save at once.
/// Kept: Today as it was, with the Looking after card, what comes next under the tiles, and only the potty
/// switch on a long press. Launch with "-debugCareCard 1" to see it.
enum TodayTrial {
    static var careInCards: Bool { !UserDefaults.standard.bool(forKey: "debugCareCard") }
}

/// How a chip shows it has gone a while past its usual gap: the word "due" after it ("Nails 10 days ago · due"),
/// chosen by Tom on 8 December 2026 because the dot alone did not explain itself. Never "overdue", never red.
/// Kept, to compare: launch with "-debugChipMark 1" for the wattle dot, 2 both numbers, 3 a tinted chip,
/// 4 a small clock, 5 order only, 6 said under the name, 7 no mark, 8 the word and the tint.
enum ChipMark: Int {
    case word, dot, both, tint, clock, first, underName, none, wordAndTint
    static var now: ChipMark { ChipMark(rawValue: UserDefaults.standard.integer(forKey: "debugChipMark")) ?? .word }
}

/// How the chips sit at the foot of a card: under a hairline, in one row that scrolls sideways, with any that are
/// due and any booked visit first so they are never off screen (Tom, 8 December 2026, option 2 of four).
/// Kept: launch with "-debugChipRow 0" for chips that wrap onto as many rows as they need, in their own order,
/// and "-debugChipDivider 0" for no hairline.
enum ChipRow {
    static var oneRow: Bool { on("debugChipRow") }
    static var divider: Bool { on("debugChipDivider") }
    private static func on(_ key: String) -> Bool {
        UserDefaults.standard.object(forKey: key) == nil || UserDefaults.standard.bool(forKey: key)
    }
}

extension Array where Element == CareChip {
    /// Those past their usual gap, then booked visits, then the rest; each group in its own order.
    var dueAndBookedFirst: [CareChip] {
        filter(\.pastUsual) + filter { !$0.pastUsual && $0.booked != nil } + filter { !$0.pastUsual && $0.booked == nil }
    }
}

/// What the touch-and-hold menus save. Each is for one child, the one whose card was held, and each leaves
/// an Undo on Today. Nothing here saves a medicine, a vaccination, a temperature or a weight: those are only
/// ever logged from their own sheet.
extension FamilyStore {
    /// "5 minutes ago", "10 minutes ago", "15 minutes ago".
    static let quickMinutes = [5, 10, 15]

    /// A nappy now: "Wet", "Dirty" or "Both", as the log sheet saves them.
    @discardableResult
    func quickNappy(_ detail: String, for child: Child, at time: Date = .now) -> Event? {
        guard canLog, ["Wet", "Dirty", "Both"].contains(detail) else { return nil }
        return logEach(.nappy, for: [child], at: time, detail: detail).first
    }

    /// This child's last bottle with an amount, to offer again.
    func lastBottle(for child: Child) -> Event? {
        guard child.uses(.bottle), let last = latest(.bottle, for: child), last.isLive, last.amountML > 0 else { return nil }
        return last
    }

    /// The same bottle again, now: the amount and the milk of this child's last one.
    @discardableResult
    func quickSameBottle(for child: Child, at time: Date = .now) -> Event? {
        guard canLog, let last = lastBottle(for: child) else { return nil }
        return logEach(.bottle, for: [child], at: time, amountML: last.amountML, detail: last.detail).first
    }

    /// Starts a breastfeed's timer on one side. Nothing if a feed is already running: its timers are the place
    /// to change sides. Undo takes the timer away again.
    @discardableResult
    func quickBreastfeed(_ side: String, for child: Child) -> Event? {
        guard canLog, child.uses(.breastfeed), ["Left", "Right"].contains(side), activeFeed(for: child) == nil else { return nil }
        tapFeedSide(side, for: child)
        guard let feed = activeFeed(for: child) else { return nil }
        lastSaved = LastSaved(events: [feed], undo: .delete)
        return feed
    }

    /// Which of 5, 10 and 15 minutes ago this child could have fallen asleep: awake now, and after they last woke.
    func fellAsleepChoices(for child: Child, now: Date = .now) -> [Int] {
        guard activeSleep(for: child) == nil else { return [] }
        let woke = lastWoke(for: child) ?? .distantPast
        return Self.quickMinutes.filter { now.addingTimeInterval(Double(-$0) * 60) > woke }
    }

    /// A sleep that began a few minutes ago and is still going. Undo takes it away.
    @discardableResult
    func quickFellAsleep(minutesAgo: Int, for child: Child, now: Date = .now) -> Event? {
        guard canLog, fellAsleepChoices(for: child, now: now).contains(minutesAgo) else { return nil }
        startSleep(for: child, at: now.addingTimeInterval(Double(-minutesAgo) * 60))
        guard let sleep = activeSleep(for: child) else { return nil }
        lastSaved = LastSaved(events: [sleep], undo: .delete)
        return sleep
    }

    /// Which of 5, 10 and 15 minutes ago this child could have woken: asleep now, since before then, and not
    /// back before the end of a waking in the night.
    func wokeChoices(for child: Child, now: Date = .now) -> [Int] {
        guard let sleep = activeSleep(for: child), let start = sleep.startedAt else { return [] }
        let from = max(start, sleep.wakingIntervals.map(\.end).max() ?? start)
        return Self.quickMinutes.filter { now.addingTimeInterval(Double(-$0) * 60) > from }
    }

    /// Ends the sleep that is running, a few minutes ago. Undo puts the child back to sleep.
    @discardableResult
    func quickWoke(minutesAgo: Int, for child: Child, now: Date = .now) -> Event? {
        guard canLog, wokeChoices(for: child, now: now).contains(minutesAgo), let sleep = activeSleep(for: child) else { return nil }
        endSleep(for: child, at: now.addingTimeInterval(Double(-minutesAgo) * 60))
        return sleep
    }

    /// Something looked after, done now.
    @discardableResult
    func quickCare(_ item: CareItem, for child: Child, at time: Date = .now) -> Event? {
        guard canLog else { return nil }
        return logEach(.care, for: [child], at: time, detail: item.key).first
    }
}

extension CareItem {
    /// The name on a chip, where there is little room: "Teeth" for brushing teeth.
    var chipName: String { key == CareItem.brushing.key ? "Teeth" : name }
}

/// One of a child's Looking after chips: the item, what to say beside it, and the soft mark.
struct CareChip: Identifiable {
    let item: CareItem
    /// "3 days ago", "Twice today", "Booked · Tuesday 10:30".
    let text: String
    /// Past its usual gap. Shown as the word "due" after it (see `ChipMark`), never as "overdue" and never red.
    let pastUsual: Bool
    /// A visit booked and not yet marked done.
    let booked: Event?
    /// How often it usually happens, for the menu.
    let gap: CareGap?
    var id: String { item.key }
}

extension FamilyStore {
    /// The chips for one child's card: everything logged or booked for them, in the usual order. The same
    /// things, and the same words, as their lines on the Looking after card.
    func careChips(for child: Child, now: Date = .now) -> [CareChip] {
        let index = careIndex(for: child)
        return careItems().compactMap { item in
            guard let entry = index[item.key] else { return nil }
            if let visit = entry.booked, let at = visit.startedAt {
                return CareChip(item: item, text: CareLine.booked(at, now: now), pastUsual: false, booked: visit, gap: nil)
            }
            guard let last = entry.done.last?.startedAt else { return nil }
            let gap = careGap(item, for: child, done: entry.done)
            return CareChip(item: item, text: CareLine.doneText(item, entry.done, last: last, now: now),
                            pastUsual: CareLine.pastUsual(last: last, gap: gap, now: now), booked: nil, gap: gap)
        }
    }
}

extension CareLine {
    /// For brushing, today's count ("Twice today"); for the rest, how long since. As the Looking after card says it.
    static func doneText(_ item: CareItem, _ done: [Event], last: Date, now: Date = .now) -> String {
        if item.key == CareItem.brushing.key {
            let today = done.filter { Calendar.current.isDate($0.startedAt ?? .distantPast, inSameDayAs: now) }.count
            switch today {
            case 0: break
            case 1: return "Once today"
            case 2: return "Twice today"
            default: return "\(today) times today"
            }
        }
        return since(last, now: now)
    }
}
