import CoreData
import XCTest
@testable import Puggle

/// The touch-and-hold menus on Today: each quick save is for the right child, of the right kind, at the right
/// time, and Undo takes it away again.
@MainActor
final class QuickSaveTests: XCTestCase {
    private var store: FamilyStore!
    private var bea: Child!
    private var ollie: Child!

    override func setUp() async throws {
        store = FamilyStore(persistence: Persistence(inMemory: true))
        store.isSample = true
        bea = store.addChild(name: "Bea", birthDate: Date.now.addingTimeInterval(-900 * 86_400), colourIndex: 1, feeding: .neither)
        ollie = store.addChild(name: "Ollie", birthDate: Date.now.addingTimeInterval(-150 * 86_400), colourIndex: 0, feeding: .both)
    }

    private func live(_ child: Child, _ kind: EventKind) -> [Event] {
        (child.events ?? []).filter { $0.kind == kind && $0.isLive && !$0.isDeleted }
    }

    private func assertClose(_ date: Date?, _ expected: Date, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(date?.timeIntervalSince1970 ?? 0, expected.timeIntervalSince1970, accuracy: 2, file: file, line: line)
    }

    /// Undo from the bar on Today.
    private func undo() {
        XCTAssertEqual(store.lastSaved?.undo, .delete)
        store.undoLastSaved()
    }

    func testNappyIsForTheChildHeldAndUndoRemovesIt() {
        for detail in ["Wet", "Dirty", "Both"] {
            let now = Date.now
            let event = store.quickNappy(detail, for: ollie)
            XCTAssertEqual(event?.kind, .nappy)
            XCTAssertEqual(event?.detail, detail)
            XCTAssertEqual(event?.sortedChildren, [ollie])
            assertClose(event?.startedAt, now)
            XCTAssertEqual(live(ollie, .nappy).count, 1)
            XCTAssertTrue(live(bea, .nappy).isEmpty)
            undo()
            XCTAssertTrue(live(ollie, .nappy).isEmpty)
            XCTAssertNil(store.lastSaved)
        }
        XCTAssertNil(store.quickNappy("Paracetamol", for: ollie))
    }

    func testSameBottleAgainCopiesTheLastOneForThatChildOnly() {
        // Nothing to copy yet, and nothing for a child who takes no bottle.
        XCTAssertNil(store.lastBottle(for: ollie))
        XCTAssertNil(store.quickSameBottle(for: ollie))
        store.logEach(.bottle, for: [ollie], at: Date.now.addingTimeInterval(-3 * 3600), amountML: 150, detail: "Formula")
        XCTAssertNil(store.quickSameBottle(for: bea))
        XCTAssertTrue(live(bea, .bottle).isEmpty)

        let now = Date.now
        let event = store.quickSameBottle(for: ollie)
        XCTAssertEqual(event?.kind, .bottle)
        XCTAssertEqual(event?.amountML, 150)
        XCTAssertEqual(event?.detail, "Formula")
        XCTAssertEqual(event?.sortedChildren, [ollie])
        assertClose(event?.startedAt, now)
        XCTAssertEqual(live(ollie, .bottle).count, 2)
        undo()
        XCTAssertEqual(live(ollie, .bottle).count, 1)
        XCTAssertEqual(live(ollie, .bottle).first?.amountML, 150)
    }

    func testBreastfeedStartsOnTheSidePickedAndUndoTakesTheTimerAway() {
        for side in ["Left", "Right"] {
            let now = Date.now
            let feed = store.quickBreastfeed(side, for: ollie)
            XCTAssertEqual(feed?.kind, .breastfeed)
            XCTAssertEqual(feed?.runningSide, side)
            XCTAssertEqual(feed?.sortedChildren, [ollie])
            assertClose(feed?.startedAt, now)
            XCTAssertNotNil(store.activeFeed(for: ollie))
            // One running: a second is not started over it.
            XCTAssertNil(store.quickBreastfeed("Left", for: ollie))
            XCTAssertEqual(live(ollie, .breastfeed).count, 1)
            undo()
            XCTAssertNil(store.activeFeed(for: ollie))
            XCTAssertTrue(live(ollie, .breastfeed).isEmpty)
        }
        // Bea is not breastfed.
        XCTAssertNil(store.quickBreastfeed("Left", for: bea))
        XCTAssertTrue(live(bea, .breastfeed).isEmpty)
    }

    func testFellAsleepStartsTheSleepThatLongAgoAndUndoRemovesIt() {
        for minutes in FamilyStore.quickMinutes {
            let now = Date.now
            let sleep = store.quickFellAsleep(minutesAgo: minutes, for: bea, now: now)
            XCTAssertEqual(sleep?.kind, .sleep)
            XCTAssertEqual(sleep?.sortedChildren, [bea])
            assertClose(sleep?.startedAt, now.addingTimeInterval(Double(-minutes) * 60))
            XCTAssertNil(sleep?.endedAt)
            XCTAssertEqual(store.activeSleep(for: bea), sleep)
            XCTAssertNil(store.activeSleep(for: ollie))
            // Asleep already: nothing more is offered or saved.
            XCTAssertTrue(store.fellAsleepChoices(for: bea, now: now).isEmpty)
            XCTAssertNil(store.quickFellAsleep(minutesAgo: 5, for: bea, now: now))
            undo()
            XCTAssertNil(store.activeSleep(for: bea))
            XCTAssertTrue(live(bea, .sleep).isEmpty)
        }
        XCTAssertNil(store.quickFellAsleep(minutesAgo: 45, for: bea))
    }

    func testFellAsleepIsNeverBeforeTheyLastWoke() {
        let now = Date.now
        // Woke seven minutes ago: only "5 minutes ago" fits.
        store.logEach(.sleep, for: [bea], at: now.addingTimeInterval(-3600), end: now.addingTimeInterval(-7 * 60))
        XCTAssertEqual(store.fellAsleepChoices(for: bea, now: now), [5])
        XCTAssertNil(store.quickFellAsleep(minutesAgo: 10, for: bea, now: now))
        XCTAssertNil(store.activeSleep(for: bea))
        XCTAssertNotNil(store.quickFellAsleep(minutesAgo: 5, for: bea, now: now))
    }

    func testWokeEndsTheSleepThatLongAgoAndUndoPutsThemBackToSleep() {
        let now = Date.now
        store.startSleep(for: ollie, at: now.addingTimeInterval(-12 * 60))
        // Asleep for twelve minutes: fifteen minutes ago is before it began.
        XCTAssertEqual(store.wokeChoices(for: ollie, now: now), [5, 10])
        XCTAssertNil(store.quickWoke(minutesAgo: 15, for: ollie, now: now))
        XCTAssertNotNil(store.activeSleep(for: ollie))
        XCTAssertNil(store.quickWoke(minutesAgo: 5, for: bea, now: now))

        let sleep = store.quickWoke(minutesAgo: 10, for: ollie, now: now)
        XCTAssertEqual(sleep?.sortedChildren, [ollie])
        assertClose(sleep?.endedAt, now.addingTimeInterval(-10 * 60))
        XCTAssertNil(store.activeSleep(for: ollie))
        XCTAssertEqual(store.lastSaved?.undo, .resumeSleep)
        store.undoLastSaved()
        XCTAssertEqual(store.activeSleep(for: ollie), sleep)
        XCTAssertNil(sleep?.endedAt)
    }

    func testDoneNowIsThatItemForThatChildAndUndoRemovesIt() {
        let now = Date.now
        let event = store.quickCare(.bath, for: bea)
        XCTAssertEqual(event?.kind, .care)
        XCTAssertEqual(event?.detail, CareItem.bath.key)
        XCTAssertFalse(event?.isBooked ?? true)
        XCTAssertEqual(event?.sortedChildren, [bea])
        assertClose(event?.startedAt, now)
        XCTAssertEqual(store.careChips(for: bea).map(\.item.key), [CareItem.bath.key])
        XCTAssertTrue(store.careChips(for: ollie).isEmpty)
        undo()
        XCTAssertTrue(live(bea, .care).isEmpty)
        XCTAssertTrue(store.careChips(for: bea).isEmpty)
    }

    func testAViewerSavesNothing() {
        store.logEach(.bottle, for: [ollie], at: Date.now.addingTimeInterval(-3 * 3600), amountML: 150, detail: "Formula")
        store.startSleep(for: bea, at: Date.now.addingTimeInterval(-3600))
        store.lastSaved = nil
        store.role = .viewer
        XCTAssertNil(store.quickNappy("Wet", for: ollie))
        XCTAssertNil(store.quickSameBottle(for: ollie))
        XCTAssertNil(store.quickBreastfeed("Left", for: ollie))
        XCTAssertNil(store.quickFellAsleep(minutesAgo: 5, for: ollie))
        XCTAssertNil(store.quickWoke(minutesAgo: 5, for: bea))
        XCTAssertNil(store.quickCare(.bath, for: bea))
        XCTAssertNil(store.lastSaved)
        XCTAssertTrue(live(ollie, .nappy).isEmpty)
        XCTAssertEqual(live(ollie, .bottle).count, 1)
        XCTAssertNotNil(store.activeSleep(for: bea))
    }

    func testChipsSayWhatTheCardSaysAndNeverOverdue() {
        let now = Date.now
        store.logEach(.care, for: [bea], at: now.addingTimeInterval(-3 * 86_400), detail: CareItem.bath.key)
        store.logEach(.care, for: [bea], at: now.addingTimeInterval(86_400 * 3), detail: CareItem.dentist.key, dose: Event.booked)
        let chips = store.careChips(for: bea, now: now)
        XCTAssertEqual(chips.map(\.item.key), [CareItem.bath.key, CareItem.dentist.key])
        XCTAssertEqual(chips[0].text, CareLine.since(now.addingTimeInterval(-3 * 86_400), now: now))
        XCTAssertTrue(chips[0].pastUsual)
        XCTAssertNotNil(chips[1].booked)
        XCTAssertFalse(chips[1].pastUsual)
        for chip in chips { XCTAssertFalse(chip.text.lowercased().contains("overdue")) }
    }

    func testDueAndBookedChipsComeFirstInTheRow() {
        let now = Date.now
        store.logEach(.care, for: [bea], at: now.addingTimeInterval(-3600), detail: CareItem.brushing.key)
        store.logEach(.care, for: [bea], at: now.addingTimeInterval(-3 * 86_400), detail: CareItem.bath.key)
        store.logEach(.care, for: [bea], at: now.addingTimeInterval(86_400 * 3), detail: CareItem.dentist.key, dose: Event.booked)
        let chips = store.careChips(for: bea, now: now)
        XCTAssertEqual(Set(chips.map(\.item.key)), [CareItem.brushing.key, CareItem.bath.key, CareItem.dentist.key])
        XCTAssertEqual(chips.dueAndBookedFirst.map(\.item.key), [CareItem.bath.key, CareItem.dentist.key, CareItem.brushing.key])
    }
}
