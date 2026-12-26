import CoreData
import XCTest
@testable import Puggle

/// Taps from the Watch as the iPhone saves them, and Undo putting back exactly what a tap did: the cases testing
/// found on 7 December 2026.
@MainActor
final class WatchTapsTests: XCTestCase {
    private var store: FamilyStore!
    private var ollie: Child!
    private var taps: WatchTaps!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        store = FamilyStore(persistence: Persistence(inMemory: true))
        store.isSample = true
        ollie = store.addChild(name: "Ollie", birthDate: Date.now.addingTimeInterval(-150 * 86_400), colourIndex: 0, feeding: .both)
        defaults = UserDefaults(suiteName: "WatchTapsTests")
        defaults.removePersistentDomain(forName: "WatchTapsTests")
        taps = WatchTaps(store: store, defaults: defaults)
    }

    private func ago(minutes: Double) -> Date { Date.now.addingTimeInterval(-minutes * 60) }

    private func tap(_ action: WatchLink.Request.Action, at: Date = .now, detail: String? = nil) -> WatchLink.Request {
        let request = WatchLink.Request(action: action, childID: ollie.id!.uuidString, at: at, detail: detail)
        taps.take(request)
        return request
    }

    func testUndoingASideSwitchGoesBackToTheSideBefore() {
        _ = tap(.feedLeft, at: ago(minutes: 5))
        let right = tap(.feedRight)
        XCTAssertEqual(store.activeFeed(for: ollie)?.runningSide, "Right")
        taps.take(right.undo)
        XCTAssertEqual(store.activeFeed(for: ollie)?.runningSide, "Left")
    }

    func testUndoingAPauseStartsTheSideAgain() {
        _ = tap(.feedLeft, at: ago(minutes: 5))
        let pause = tap(.feedLeft)
        XCTAssertNil(store.activeFeed(for: ollie)?.runningSide)
        taps.take(pause.undo)
        XCTAssertEqual(store.activeFeed(for: ollie)?.runningSide, "Left")
    }

    func testUndoingTheFirstSideDiscardsTheFeed() {
        let left = tap(.feedLeft, at: ago(minutes: 3))
        taps.take(left.undo)
        XCTAssertNil(store.activeFeed(for: ollie))
    }

    func testASleepStartedBeforeTheyWokeCanStillBeUndone() {
        store.log(.sleep, for: [ollie], at: ago(minutes: 120), end: ago(minutes: 20))
        let start = tap(.startSleep, at: ago(minutes: 30))
        XCTAssertEqual(store.activeSleep(for: ollie)?.startedAt?.timeIntervalSince(ago(minutes: 20)) ?? 99, 0, accuracy: 2)
        taps.take(start.undo)
        XCTAssertNil(store.activeSleep(for: ollie))
    }

    func testUndoingWokeUpOnAShortSleepBringsItBack() {
        store.startSleep(for: ollie, at: ago(minutes: 0.5))
        let woke = tap(.wokeUp)
        XCTAssertNil(store.activeSleep(for: ollie))
        taps.take(woke.undo)
        XCTAssertNotNil(store.activeSleep(for: ollie))
    }

    func testUndoingWokeUpReopensTheSleep() {
        store.startSleep(for: ollie, at: ago(minutes: 40))
        let woke = tap(.wokeUp)
        taps.take(woke.undo)
        XCTAssertEqual(store.activeSleep(for: ollie)?.startedAt?.timeIntervalSince(ago(minutes: 40)) ?? 99, 0, accuracy: 2)
    }

    func testUndoOfATapThatChangedNothingLeavesAPartnersSleepAlone() {
        // A partner started it on their phone; the Watch, behind, tapped Start sleep too.
        store.startSleep(for: ollie, at: ago(minutes: 2))
        let start = tap(.startSleep)
        taps.take(start.undo)
        XCTAssertNotNil(store.activeSleep(for: ollie))
    }

    func testUndoOfWokeUpAfterAPartnerEndedTheSleepLeavesItEnded() {
        store.startSleep(for: ollie, at: ago(minutes: 60))
        store.endSleep(for: ollie)
        let woke = tap(.wokeUp)
        taps.take(woke.undo)
        XCTAssertNil(store.activeSleep(for: ollie))
    }

    func testTwoTapsAtTheSameEarlierTimeAreBothSaved() {
        let earlier = ago(minutes: 10)
        let wet = tap(.nappy, at: earlier, detail: "Wet")
        taps.take(wet.undo)
        _ = tap(.nappy, at: earlier, detail: "Dirty")
        let nappies = (ollie.events ?? []).filter { $0.kind == .nappy }
        XCTAssertEqual(nappies.map(\.detail), ["Dirty"])
    }

    func testUndoingAFinishedFeedBringsItBackPaused() {
        _ = tap(.feedLeft, at: ago(minutes: 10))
        let finish = tap(.finishFeed)
        XCTAssertNil(store.activeFeed(for: ollie))
        taps.take(finish.undo)
        XCTAssertNotNil(store.activeFeed(for: ollie))
        XCTAssertNil(store.activeFeed(for: ollie)?.runningSide)
    }

    func testRemovingAnEntryFromTheWatchsListDeletesThatOneOnly() {
        let first = tap(.nappy, at: ago(minutes: 90), detail: "Wet")
        _ = tap(.nappy, at: ago(minutes: 20), detail: "Dirty")
        taps.take(WatchLink.Request(action: .remove, childID: ollie.id!.uuidString, at: first.at, detail: "nappy"))
        XCTAssertEqual((ollie.events ?? []).filter { $0.kind == .nappy && $0.isLive }.map(\.detail), ["Dirty"])
    }

    func testAnUndoThatArrivesFirstStopsItsTap() {
        let nappy = WatchLink.Request(action: .nappy, childID: ollie.id!.uuidString, detail: "Wet")
        taps.take(nappy.undo)
        taps.take(nappy)
        XCTAssertNil(store.latest(.nappy, for: ollie))
    }
}
