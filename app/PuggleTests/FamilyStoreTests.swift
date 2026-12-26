import CoreData
import SQLite3
import XCTest
@testable import Puggle

/// The logic a family relies on every day, each test in a fresh in-memory store.
@MainActor
final class FamilyStoreTests: XCTestCase {
    private var store: FamilyStore!
    private var ollie: Child!

    override func setUp() async throws {
        store = FamilyStore(persistence: Persistence(inMemory: true))
        store.isSample = true // keeps tests from writing to this device's Recently deleted
        ollie = store.addChild(name: "Ollie", birthDate: Date.now.addingTimeInterval(-150 * 86_400),
                               colourIndex: 0, feeding: .both)
    }

    private func ago(minutes: Double) -> Date { Date.now.addingTimeInterval(-minutes * 60) }

    // MARK: Foods

    func testFoodsTriedGoBackToTheFirstTimeEatenAndLeaveOutWhatWasOnlyOffered() {
        store.log(.solids, for: [ollie], at: ago(minutes: 5000), detail: "Pear", dose: "Not today")
        store.log(.solids, for: [ollie], at: ago(minutes: 3000), detail: "pear ", dose: "Some")
        store.log(.solids, for: [ollie], at: ago(minutes: 100), detail: "Pear")
        store.log(.solids, for: [ollie], at: ago(minutes: 50), detail: "Egg", dose: "Not today")
        store.log(.solids, for: [ollie], at: ago(minutes: 40), detail: "  ")
        let foods = store.foodsTried(for: ollie)
        XCTAssertEqual(foods.map(\.name), ["Pear"])
        XCTAssertEqual(foods.first?.entries.count, 3)
        XCTAssertEqual(foods.first?.first.timeIntervalSinceNow ?? 0, -3000 * 60, accuracy: 5)
    }

    /// What the shelf shows as a food is saved, or nil when the sheet should only close.
    private func landing(_ food: String, minutes: Double = 1, went: String? = nil) -> FoodLanding? {
        let before = store.foodsTried(for: ollie)
        store.log(.solids, for: [ollie], at: ago(minutes: minutes), detail: food, dose: went)
        return FoodLanding(child: "Ollie", before: before, after: store.foodsTried(for: ollie))
    }

    func testOnlyAFoodsFirstTimeLandsOnTheShelf() {
        XCTAssertEqual(landing("Pear", minutes: 3000)?.foods.map(\.name), ["Pear"], "the very first food")
        XCTAssertNil(landing("pear "), "had before, however it is typed")
        XCTAssertNil(landing("Egg", went: "Not today"), "offered, not eaten")
        XCTAssertEqual(landing("Egg", went: "Some")?.place, 0, "eaten for the first time after being turned down")
        XCTAssertNil(landing(" "), "no food was named")
    }

    func testAFoodLoggedForAnEarlierDayLandsWhereItBelongs() {
        _ = landing("Pear", minutes: 3000)
        _ = landing("Carrot", minutes: 1000)
        let late = landing("Mango", minutes: 2000)
        XCTAssertEqual(late?.place, 1)
        XCTAssertEqual(late?.new.name, "Mango")
        XCTAssertEqual(late?.others.map(\.name), ["Carrot", "Pear"])
        XCTAssertEqual(late?.more, false)
    }

    func testAFoodTooFarDownTheShelfToSeeDoesNotLand() {
        for number in 1...FoodLanding.most { _ = landing("Food \(number)", minutes: Double(number)) }
        XCTAssertNil(landing("Mango", minutes: 5000))
        let new = landing("Papaya", minutes: 0)
        XCTAssertEqual(new?.place, 0)
        XCTAssertEqual(new?.foods.count, FoodLanding.most)
        XCTAssertEqual(new?.more, true)
    }

    func testFoodsAreFoundByWholeWords() {
        XCTAssertEqual(DrawnFood.named(in: "Fish and peas"), [.fish, .peas])
        XCTAssertEqual(DrawnFood.named(in: "Mashed sweet potatoes"), [.sweetPotato])
        XCTAssertEqual(DrawnFood.named(in: "Toast with peanut butter"), [.toast, .nutButter])
        XCTAssertEqual(DrawnFood.named(in: "Cheese sandwich"), [.cheeseSandwich])
        XCTAssertEqual(DrawnFood.named(in: "Ham sandwich"), [.sandwich])
        XCTAssertEqual(DrawnFood.named(in: "Eggs"), [.egg])
        for other in ["Eggplant", "Pineapple", "Peach", "Licorice"] { XCTAssertEqual(DrawnFood.named(in: other), [], other) }
    }

    // MARK: Logging and undo

    func testLoggingABottleKeepsItsDetails() {
        let events = store.logEach(.bottle, for: [ollie], at: ago(minutes: 5), amountML: 150, detail: "Formula")
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(store.latest(.bottle, for: ollie)?.amountML, 150)
        XCTAssertEqual(store.latest(.bottle, for: ollie)?.summary, "Bottle · 150 ml · Formula")
    }

    func testUndoRemovesWhatWasJustSaved() {
        store.logEach(.nappy, for: [ollie], detail: "Wet")
        XCTAssertNotNil(store.latest(.nappy, for: ollie))
        store.undoLastSaved()
        XCTAssertNil(store.latest(.nappy, for: ollie))
        XCTAssertNil(store.lastSaved)
    }

    func testASleepOrFeedStartedEarlierOnTheWatchStartsThen() {
        store.startSleep(for: ollie, at: ago(minutes: 20))
        XCTAssertEqual(store.activeSleep(for: ollie)?.startedAt?.timeIntervalSinceNow ?? 0, -1200, accuracy: 2)
        store.endSleep(for: ollie)
        store.tapFeedSide("Left", for: ollie, at: ago(minutes: 10))
        let feed = store.activeFeed(for: ollie)
        XCTAssertEqual(feed?.startedAt?.timeIntervalSinceNow ?? 0, -600, accuracy: 2)
        XCTAssertEqual(feed?.feedSeconds("Left") ?? 0, 600, accuracy: 2)
        // A time ahead of now is taken as now.
        store.finishFeed(for: ollie)
        store.startSleep(for: ollie, at: Date.now.addingTimeInterval(600))
        XCTAssertLessThanOrEqual(store.activeSleep(for: ollie)?.startedAt ?? .distantFuture, .now)
    }

    func testTwinsBottlesAreOnePerChildWithTheirOwnAmounts() {
        let bea = store.addChild(name: "Bea", birthDate: ollie.birthDate!, colourIndex: 1, feeding: .bottle)
        let events = store.logBottles([(ollie, 120), (bea, 90)], at: .now, detail: "Formula", note: nil)
        XCTAssertEqual(events.count, 2)
        XCTAssertEqual(store.latest(.bottle, for: ollie)?.amountML, 120)
        XCTAssertEqual(store.latest(.bottle, for: bea)?.amountML, 90)
    }

    func testLogAgainCopiesTheEntryAtTheTimeNow() {
        let first = store.logEach(.bottle, for: [ollie], at: ago(minutes: 180), amountML: 160, detail: "Formula")[0]
        let again = store.logAgain(first)
        XCTAssertEqual(again.count, 1)
        XCTAssertEqual(again[0].amountML, 160)
        XCTAssertEqual(again[0].detail, "Formula")
        XCTAssertLessThan(abs(again[0].startedAt!.timeIntervalSinceNow), 5)
    }

    func testMedicinesAndSleepsAreNotOfferedAgain() {
        let medicine = store.logEach(.medicine, for: [ollie], detail: "Calpol", dose: "2.5 ml")[0]
        XCTAssertFalse(store.canLogAgain(medicine))
        XCTAssertTrue(store.logAgain(medicine).isEmpty)
    }

    // MARK: Deleting and bringing back

    func testDeletedEntryCanBeRestoredWithItsDetails() {
        let bottle = store.logEach(.bottle, for: [ollie], at: ago(minutes: 30), amountML: 150, detail: "Breast milk",
                                   note: "Before bath")[0]
        let id = bottle.id
        store.delete(bottle)
        XCTAssertNil(store.latest(.bottle, for: ollie))
        let gone = try! XCTUnwrap(store.justDeleted)
        let back = try! XCTUnwrap(store.restore(gone))
        XCTAssertEqual(back.id, id)
        XCTAssertEqual(back.amountML, 150)
        XCTAssertEqual(back.detail, "Breast milk")
        XCTAssertEqual(back.note, "Before bath")
        XCTAssertEqual(back.sortedChildren, [ollie])
    }

    func testUndoingARestoreKeepsTheEntryToBringBack() {
        let nappy = store.logEach(.nappy, for: [ollie], at: ago(minutes: 10), detail: "Wet")[0]
        let id = nappy.id
        store.delete(nappy)
        _ = try! XCTUnwrap(store.restore(try! XCTUnwrap(store.justDeleted)))
        XCTAssertNil(store.justDeleted)
        store.undoLastSaved()
        XCTAssertNil(store.latest(.nappy, for: ollie))
        // Undone again, it is a delete like any other: the bar offers it back.
        let gone = try! XCTUnwrap(store.justDeleted)
        XCTAssertEqual(gone.id, id)
        XCTAssertEqual(try! XCTUnwrap(store.restore(gone)).detail, "Wet")
    }

    func testDeletingAnEntryTwiceKeepsTheFirstUndo() {
        let nappy = store.logEach(.nappy, for: [ollie], at: ago(minutes: 10), detail: "Wet")[0]
        let id = nappy.id
        store.delete(nappy)
        store.delete(nappy)
        let gone = try! XCTUnwrap(store.justDeleted)
        XCTAssertEqual(gone.id, id)
        XCTAssertEqual(try! XCTUnwrap(store.restore(gone)).detail, "Wet")
    }

    func testRestoreWaitsUntilAnotherSaveClearsTheUndo() {
        let nappy = store.logEach(.nappy, for: [ollie], detail: "Wet")[0]
        store.delete(nappy)
        XCTAssertNotNil(store.justDeleted)
        store.logEach(.nappy, for: [ollie], detail: "Dirty")
        XCTAssertNil(store.justDeleted, "a new save replaces the Deleted bar with Last saved")
    }

    // MARK: Sleep

    func testSleepStartsAndEnds() {
        store.startSleep(for: ollie)
        XCTAssertNotNil(store.activeSleep(for: ollie))
        store.endSleep(for: ollie)
        XCTAssertNil(store.activeSleep(for: ollie))
        XCTAssertNotNil(store.latest(.sleep, for: ollie)?.endedAt)
    }

    func testOnlyOneOpenSleepPerChild() {
        store.startSleep(for: ollie)
        store.startSleep(for: ollie)
        XCTAssertEqual((ollie.events ?? []).filter { $0.kind == .sleep }.count, 1)
    }

    func testANightWakingIsLeftOutOfTheSleepTotal() {
        let sleep = store.log(.sleep, for: [ollie], at: ago(minutes: 300), end: ago(minutes: 20))
        sleep.addWaking(from: ago(minutes: 200), to: ago(minutes: 170))
        let asleep = sleep.asleepSeconds(from: sleep.startedAt!, to: sleep.endedAt!)
        XCTAssertEqual(asleep / 60, 250, accuracy: 1, "280 minutes in bed, 30 awake")
        XCTAssertEqual(sleep.wokeText, "Woke once")
    }

    func testBackToSleepCarriesOnTheSameSleepAndUndoEndsItAgain() {
        let sleep = store.log(.sleep, for: [ollie], at: ago(minutes: 240), end: ago(minutes: 10))
        store.resumeSleep(sleep)
        XCTAssertNil(sleep.endedAt)
        XCTAssertEqual(sleep.wakingIntervals.count, 1)
        store.undoLastSaved()
        XCTAssertNotNil(sleep.endedAt)
        XCTAssertEqual(sleep.wakingIntervals.count, 0)
    }

    func testTwinsGoDownTogetherWithOneUndo() {
        let bea = store.addChild(name: "Bea", birthDate: ollie.birthDate!, colourIndex: 1)
        store.startSleep(for: [ollie, bea])
        XCTAssertNotNil(store.activeSleep(for: ollie))
        XCTAssertNotNil(store.activeSleep(for: bea))
        store.undoLastSaved()
        XCTAssertNil(store.activeSleep(for: ollie))
        XCTAssertNil(store.activeSleep(for: bea))
    }

    // MARK: Feeds

    func testFeedTimerFinishesWithTheSideUsed() {
        store.tapFeedSide("Left", for: ollie)
        XCTAssertNotNil(store.activeFeed(for: ollie))
        store.finishFeed(for: ollie)
        XCTAssertNil(store.activeFeed(for: ollie))
        XCTAssertEqual(store.latest(.breastfeed, for: ollie)?.detail, "Left")
    }

    func testAFeedLeftRunningForTwoHoursIsQueried() {
        let feed = store.log(.breastfeed, for: [ollie], at: ago(minutes: 120))
        feed.runningSide = "Left"
        feed.sideStartedAt = ago(minutes: 120)
        XCTAssertEqual(store.staleFeed(among: [ollie]), feed)
    }

    // MARK: Medicines

    func testNextDoseWaitsForTheGapTheParentSet() {
        let name = "Test syrup \(UUID().uuidString.prefix(6))"
        MedicineRules.set(gap: 4, limit: nil, for: name)
        store.logEach(.medicine, for: [ollie], at: ago(minutes: 60), detail: name)
        let next = try! XCTUnwrap(store.nextDose(of: name, for: ollie))
        XCTAssertEqual(next.timeIntervalSinceNow / 60, 180, accuracy: 1)
        MedicineRules.set(gap: nil, limit: nil, for: name)
    }

    func testTheDailyLimitHoldsTheNextDoseUntilTheFirstDropsOut() {
        let name = "Test drops \(UUID().uuidString.prefix(6))"
        MedicineRules.set(gap: 1, limit: 2, for: name)
        store.logEach(.medicine, for: [ollie], at: ago(minutes: 600), detail: name)
        store.logEach(.medicine, for: [ollie], at: ago(minutes: 60), detail: name)
        let next = try! XCTUnwrap(store.nextDose(of: name, for: ollie))
        // The first was 10 hours ago, so a third fits 14 hours from now.
        XCTAssertEqual(next.timeIntervalSinceNow / 3600, 14, accuracy: 0.05)
        MedicineRules.set(gap: nil, limit: nil, for: name)
    }

    func testNoRulesMeansNoNextDose() {
        store.logEach(.medicine, for: [ollie], detail: "No rules here")
        XCTAssertNil(store.nextDose(of: "No rules here", for: ollie))
    }

    // MARK: Pumping

    func testMilkOnHandAddsPumpsAndTakesBreastMilkBottlesFromTheFridgeFirst() {
        store.setMilkOnHand(MilkOnHand(fridge: 0, freezer: 100))
        store.logPump(left: 60, right: 60, to: Pump.fridge, at: .now.addingTimeInterval(1), note: nil)
        store.logEach(.bottle, for: [ollie], at: .now.addingTimeInterval(2), amountML: 150, detail: "Breast milk")
        let milk = store.milkOnHand()
        XCTAssertEqual(milk.fridge, 0)
        XCTAssertEqual(milk.freezer, 70, "120 in the fridge was used first, then 30 from the freezer")
    }

    func testFormulaBottlesLeaveTheMilkAlone() {
        store.setMilkOnHand(MilkOnHand(fridge: 200, freezer: 0))
        store.logEach(.bottle, for: [ollie], at: .now.addingTimeInterval(1), amountML: 150, detail: "Formula")
        XCTAssertEqual(store.milkOnHand().fridge, 200)
    }

    // MARK: Waking together, and where a sleep is listed

    func testTwoWakingTogetherCanBeUndoneOneAtATime() {
        let bea = store.addChild(name: "Bea", birthDate: Date.now.addingTimeInterval(-900 * 86_400), colourIndex: 0)
        let ivy = store.addChild(name: "Ivy", birthDate: Date.now.addingTimeInterval(-150 * 86_400), colourIndex: 1)
        store.startSleep(for: [bea, ivy])
        store.endSleep(for: bea)
        store.endSleep(for: ivy)
        XCTAssertEqual(store.lastSaved?.events.count, 2, "both wakings are offered")
        let saved = store.lastSaved?.id

        let beasSleep = try! XCTUnwrap(store.latest(.sleep, for: bea))
        store.undo(beasSleep)
        XCTAssertNotNil(store.activeSleep(for: bea), "Bea is asleep again")
        XCTAssertNil(store.activeSleep(for: ivy), "Ivy stays awake")
        XCTAssertEqual(store.lastSaved?.events.count, 1)
        XCTAssertEqual(store.lastSaved?.id, saved, "taking one off is not a new save")

        let ivysSleep = try! XCTUnwrap(store.latest(.sleep, for: ivy))
        store.forget(ivysSleep)
        XCTAssertNil(store.lastSaved)
        XCTAssertNil(store.activeSleep(for: ivy), "dismissing changes nothing")
    }

    func testAFinishedSleepIsListedWhenItEnded() {
        let bea = store.addChild(name: "Bea", birthDate: Date.now.addingTimeInterval(-900 * 86_400), colourIndex: 0)
        let began = Date.now.addingTimeInterval(-11 * 3600), ended = Date.now.addingTimeInterval(-60)
        let sleep = store.log(.sleep, for: [bea], at: began, end: ended)
        XCTAssertEqual(sleep.listedAt, ended)
        let running = store.log(.sleep, for: [bea], at: began)
        XCTAssertEqual(running.listedAt, began, "a sleep still going is listed where it began")
        let nappy = store.log(.nappy, for: [bea], at: began, end: nil, detail: "Wet")
        XCTAssertEqual(nappy.listedAt, began)
    }

    func testANewChildNeedsABirthDateChosen() {
        var draft = ChildDraft()
        draft.name = "Ollie"
        XCTAssertFalse(draft.isComplete, "the date is never guessed")
        draft.birthDateChosen = true
        draft.birthDate = Date.now.addingTimeInterval(-900 * 86_400)
        XCTAssertTrue(draft.isComplete)
    }

    func testDeleteEverythingRemovesWhatIsOwned() {
        let ollie = store.addChild(name: "Ollie", birthDate: .now, colourIndex: 0)
        store.log(.nappy, for: [ollie], at: .now, detail: "Wet")
        XCTAssertTrue(store.deleteEverything(), "nothing is left on this phone")
        XCTAssertFalse(store.hasJoinedFamily)
    }

    // MARK: Stamps and stickers

    func testFiveStampsFillACardAndEarnItsSticker() {
        let bea = store.addChild(name: "Bea", birthDate: Date.now.addingTimeInterval(-900 * 86_400),
                                 colourIndex: 1, pottyTraining: true)
        for minutes in stride(from: 50.0, through: 10, by: -10) {
            let potty = store.logEach(.potty, for: [bea], at: ago(minutes: minutes), detail: "Wee")[0]
            store.setSticker("star:red", on: potty)
        }
        XCTAssertEqual(store.stampCards(for: bea).count, 1)
        XCTAssertEqual(store.stampCards(for: bea).first?.count, Stamp.perCard)
        let earned = store.earnedStickers(for: bea).map(\.id)
        XCTAssertTrue(earned.contains("card-1"))
        XCTAssertTrue(earned.contains("wee"))
        XCTAssertTrue(earned.contains("dry-1"))
    }

    func testAnAccidentNeverTakesAPottyDayAway() {
        let bea = store.addChild(name: "Bea", birthDate: Date.now.addingTimeInterval(-900 * 86_400),
                                 colourIndex: 1, pottyTraining: true)
        // Both on the same day whatever the time is now: just after midnight,
        // "half an hour ago" and "twenty minutes ago" fall on different days.
        let noon = Calendar.current.startOfDay(for: .now).addingTimeInterval(-12 * 3600)
        store.logEach(.potty, for: [bea], at: noon, detail: "Wee")
        store.logEach(.potty, for: [bea], at: noon.addingTimeInterval(600), detail: "Accident")
        XCTAssertTrue(store.earnedStickers(for: bea).map(\.id).contains("dry-1"), "the wee still counts")
    }

    // MARK: Export

    func testExportHasAHeaderAndARowPerEntry() throws {
        store.logEach(.bottle, for: [ollie], amountML: 120, detail: "Formula")
        store.logEach(.nappy, for: [ollie], detail: "Wet")
        let url = try XCTUnwrap(store.exportCSV())
        let lines = try String(contentsOf: url, encoding: .utf8)
            .split(whereSeparator: \.isNewline)
        XCTAssertEqual(lines.count, 3)
        XCTAssertTrue(lines[0].lowercased().contains("child"))
    }

    // MARK: Parent, helper and viewer

    func testAHelperCanChangeOnlyTheirOwnEntries() {
        store.authorOverride = "Alex"
        let theirs = store.logEach(.bottle, for: [ollie], amountML: 120)[0]
        store.authorOverride = "Nan"
        let mine = store.logEach(.nappy, for: [ollie], detail: "Wet")[0]
        store.roleOverride = .helper
        store.refreshRole()
        XCTAssertTrue(store.canLog)
        XCTAssertTrue(store.canChange(mine))
        XCTAssertFalse(store.canChange(theirs))
    }

    func testAViewerCanChangeNothing() {
        let entry = store.logEach(.nappy, for: [ollie], detail: "Wet")[0]
        store.roleOverride = .viewer
        store.refreshRole()
        XCTAssertFalse(store.canLog)
        XCTAssertFalse(store.canChange(entry))
    }

    func testAParentCanChangeAnyEntry() {
        store.authorOverride = "Nan"
        let entry = store.logEach(.nappy, for: [ollie], detail: "Wet")[0]
        store.authorOverride = "Alex"
        store.refreshRole()
        XCTAssertEqual(store.role, .parent)
        XCTAssertTrue(store.canChange(entry))
    }

    func testAViewersChangesAreNotKept() {
        store.persistence.readOnly = true
        store.logEach(.nappy, for: [ollie], detail: "Wet")
        XCTAssertNil(store.latest(.nappy, for: ollie))
        store.persistence.readOnly = false
    }

    func testPeopleAreListedHolderFirstThenByLevel() {
        let family = store.currentFamily()
        func add(_ name: String, _ role: Role, holds: Bool = false) {
            let person = Person(context: store.context)
            person.id = UUID()
            person.name = name
            person.role = role
            person.holdsFamily = holds
            person.createdAt = .now
            person.family = family
        }
        add("Pop", .viewer)
        add("Nan", .helper)
        add("Robin", .parent)
        add("Alex", .parent, holds: true)
        XCTAssertEqual(store.people().map(\.displayName), ["Alex", "Robin", "Nan", "Pop"])
    }

    // MARK: Fixes from the usability findings

    func testAHelperCannotDeleteSomeoneElsesEntryByAnyRoute() {
        store.authorOverride = "Alex"
        let theirs = store.logEach(.nappy, for: [ollie], detail: "Wet")[0]
        store.startSleep(for: ollie)
        store.authorOverride = "Nan"
        store.roleOverride = .helper
        store.refreshRole()
        store.delete(theirs)
        XCTAssertTrue(theirs.isLive, "The store itself refuses, whatever screen asked")
        // A sleep someone else started moments ago is ended, not removed.
        store.cancelSleep(for: ollie)
        XCTAssertNil(store.activeSleep(for: ollie))
        XCTAssertNotNil(store.latest(.sleep, for: ollie))
    }

    func testAChildDraftSaysWhatIsMissing() {
        var draft = ChildDraft()
        XCTAssertEqual(draft.missing, "Add a name to carry on.")
        draft.name = "Ivy"
        XCTAssertEqual(draft.missing, "Choose a birth date to carry on.")
        draft.birthDateChosen = true
        draft.birthDate = Date.now.addingTimeInterval(-60 * 86_400)
        XCTAssertEqual(draft.missing, "Choose how they feed to carry on.")
        draft.feeding = .neither
        XCTAssertNil(draft.missing)
        XCTAssertTrue(draft.isComplete)
    }

    func testSmallFeedsMoveInSmallSteps() {
        guard !Units.ounces else { return }
        XCTAssertEqual(Units.volumeStep(from: 60, down: true), 10)
        XCTAssertEqual(Units.volumeStep(from: 30, down: true), 5)
        XCTAssertEqual(Units.volumeStep(from: 25, down: false), 5)
        XCTAssertEqual(Units.volumeStep(from: 30, down: false), 10)
        XCTAssertEqual(Units.volumeFloor, 5)
    }

    func testAMedicineRuleSavedForTheFamilyReachesThisPhonesCopy() {
        // As if another phone had saved it: a shared record, and nothing here yet.
        let name = "Test syrup \(UUID().uuidString.prefix(6))"
        let key = MedicineRules.key(name)
        store.isSample = false
        defer { MedicineRules.adopt(gap: nil, limit: nil, forKey: key); store.isSample = true }
        let guide = Guide(context: store.context)
        guide.id = UUID()
        guide.kindRaw = "medicine"
        guide.name = name
        guide.key = key
        guide.gapHours = 4
        guide.doseLimit = 4
        guide.updatedAt = .now
        guide.family = store.currentFamily()
        XCTAssertNil(MedicineRules.gap(for: name))
        store.syncMedicineRules()
        XCTAssertEqual(MedicineRules.gap(for: name), 4)
        XCTAssertEqual(MedicineRules.limit(for: name), 4)
        // A parent changing it here changes the shared record, not a second one.
        store.shareRule(name: name, gap: 6, limit: 3)
        XCTAssertEqual(guide.gapHours, 6)
        XCTAssertEqual((store.currentFamily().guides ?? []).filter { $0.key == key }.count, 1)
    }

    // MARK: Backups

    private func shelf() -> BackupShelf {
        BackupShelf(directory: FileManager.default.temporaryDirectory.appendingPathComponent("backups-\(UUID().uuidString)"))
    }

    func testBringingBackWhatIsMissingRemovesNothing() throws {
        store.backups = shelf()
        store.logEach(.bottle, for: [ollie], at: ago(minutes: 30), amountML: 120)
        let lost = store.logEach(.nappy, for: [ollie], at: ago(minutes: 20), detail: "Wet")[0]
        let entry = try XCTUnwrap(store.backUp(.manual))
        XCTAssertEqual(entry.entries, 2)
        store.delete(lost)
        store.logEach(.note, for: [ollie], note: "Logged after the backup")
        let copy = try XCTUnwrap(store.backups.load(entry))
        let back = store.restoreMissing(from: copy)
        XCTAssertEqual(back.entries, 1)
        XCTAssertNotNil(store.latest(.nappy, for: ollie))
        XCTAssertNotNil(store.latest(.note, for: ollie), "What was logged since is kept")
        XCTAssertTrue(store.restoreMissing(from: copy).isNothing, "A second time adds nothing twice")
    }

    func testADeletedChildComesBackWithTheirEntries() throws {
        store.backups = shelf()
        store.logEach(.bottle, for: [ollie], amountML: 150)
        let entry = try XCTUnwrap(store.backUp(.manual))
        store.delete(ollie)
        let back = store.restoreMissing(from: try XCTUnwrap(store.backups.load(entry)))
        XCTAssertEqual(back.children, 1)
        let children = store.currentFamily().children ?? []
        XCTAssertEqual(children.first?.name, "Ollie")
        XCTAssertEqual(children.first?.events?.count, 1)
    }

    func testGoingBackExactlyDropsWhatCameAfterAndCanBeTakenBack() throws {
        store.backups = shelf()
        store.logEach(.bottle, for: [ollie], at: ago(minutes: 30), amountML: 120)
        let entry = try XCTUnwrap(store.backUp(.manual))
        store.logEach(.nappy, for: [ollie], detail: "Wet")
        XCTAssertTrue(store.restoreExactly(from: try XCTUnwrap(store.backups.load(entry))))
        let family = store.currentFamily()
        XCTAssertEqual(family.events?.count, 1)
        XCTAssertEqual(family.children?.count, 1)
        // The moment before going back was kept too.
        let before = try XCTUnwrap(store.backups.entries.first { $0.reason == BackupReason.beforeRestore.rawValue })
        XCTAssertEqual(before.entries, 2)
    }

    /// A backup of one's own family never replaces a family joined since, however it is asked for.
    func testABackupOfAnotherFamilyCannotReplaceAJoinedOne() throws {
        store.isSample = false
        store.backups = shelf()
        defer { store.isSample = true }
        store.logEach(.bottle, for: [ollie], amountML: 120)
        let mine = try XCTUnwrap(store.backups.load(try XCTUnwrap(store.backUp(.manual))))
        let (family, bea) = joinedFamily()
        store.roleOverride = .parent
        store.refreshRole()
        defer { store.roleOverride = nil }
        store.logEach(.nappy, for: [bea], detail: "Wet")
        XCTAssertEqual(store.origin(of: mine), .another)
        XCTAssertFalse(store.canGoBackExactly(to: mine))
        for told in [BackupOrigin.this, .another, .unknown] { XCTAssertFalse(store.restoreExactly(from: mine, knowing: told)) }
        XCTAssertEqual((family.children ?? []).map(\.displayName), ["Bea"])
        XCTAssertEqual(family.events?.count, 1)

        // One from before backups said whose they were is asked about, and does nothing until it has been.
        var old = mine
        old.familyID = nil
        XCTAssertEqual(store.origin(of: old), .unknown)
        XCTAssertFalse(store.restoreExactly(from: old))
        XCTAssertEqual(family.events?.count, 1)

        // The joined family's own backup still works.
        let theirs = try XCTUnwrap(store.snapshot(reason: .manual))
        store.logEach(.nappy, for: [bea], detail: "Dirty")
        XCTAssertTrue(store.restoreExactly(from: theirs))
        XCTAssertEqual(store.currentFamily().events?.count, 1)
        XCTAssertEqual((store.currentFamily().children ?? []).map(\.displayName), ["Bea"])
    }

    /// Deleting everything makes a new family, and the backup made just before must still go back.
    func testAfterDeletingEverythingTheBackupStillGoesBack() throws {
        store.backups = shelf()
        store.logEach(.bottle, for: [ollie], amountML: 120)
        let before = try XCTUnwrap(store.snapshot(reason: .beforeDeleteEverything))
        store.context.delete(store.currentFamily())
        for child in [ollie!] { store.context.delete(child) }
        store.persistence.save()
        XCTAssertEqual(store.origin(of: before), .this, "Nothing here to write over")
        // Started again with someone new: asked first, then done.
        store.addChild(name: "Bea", birthDate: ago(minutes: 1_300_000), colourIndex: 1)
        XCTAssertEqual(store.origin(of: before), .another)
        XCTAssertFalse(store.restoreExactly(from: before))
        XCTAssertTrue(store.restoreExactly(from: before, knowing: .another))
        XCTAssertEqual((store.currentFamily().children ?? []).map(\.displayName), ["Ollie"])
    }

    /// Going back stops if how things are now can't be kept first.
    func testGoingBackStopsWhenNoCopyCanBeKept() throws {
        store.logEach(.bottle, for: [ollie], amountML: 120)
        let copy = try XCTUnwrap(store.snapshot(reason: .manual))
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("not-a-folder-\(UUID().uuidString)")
        try Data("x".utf8).write(to: file)
        store.backups = BackupShelf(directory: file)
        store.logEach(.nappy, for: [ollie], detail: "Wet")
        XCTAssertFalse(store.restoreExactly(from: copy))
        XCTAssertEqual(store.currentFamily().events?.count, 2)
    }

    /// Backups made before they named their family still open.
    func testABackupWithoutAFamilyStillOpens() throws {
        let copy = try XCTUnwrap(store.snapshot(reason: .manual))
        let encoder = JSONEncoder()
        var fields = try XCTUnwrap(JSONSerialization.jsonObject(with: encoder.encode(copy)) as? [String: Any])
        XCTAssertNotNil(fields.removeValue(forKey: "familyID"))
        let old = try JSONDecoder().decode(FamilySnapshot.self, from: JSONSerialization.data(withJSONObject: fields))
        XCTAssertNil(old.familyID)
        XCTAssertEqual(old.children.count, 1)
    }

    private func warning(at hours: Double, gap: Double? = nil, limit: Int? = nil, besides: Event? = nil) -> String? {
        store.doseWarning(for: " calpol ", child: ollie, at: noon.addingTimeInterval(hours * 3600), gap: gap, limit: limit, besides: besides)
    }
    private var noon: Date { Date(timeIntervalSince1970: 1_790_000_000) }
    @discardableResult private func dose(_ hours: Double) -> Event {
        store.log(.medicine, for: [ollie], at: noon.addingTimeInterval(hours * 3600), detail: "Calpol")
    }

    /// Two doses either side, and a most of four: each side passes alone, and the five together do not.
    func testADoseAddedBetweenOthersIsCountedWithThemAll() {
        [-10, -5, 5, 10].forEach { dose($0) }
        XCTAssertNotNil(warning(at: 0, limit: 4))
        XCTAssertTrue(warning(at: 0, limit: 4)?.contains("5 doses") ?? false)
        XCTAssertNil(warning(at: 0, limit: 5))
    }

    /// Doses either side that are never within the same 24 hours do not add up.
    func testDosesFurtherApartThanADayDoNotAddUp() {
        [-20, -15, 15, 20].forEach { dose($0) }
        XCTAssertNil(warning(at: 0, limit: 3))
        XCTAssertNotNil(warning(at: 0, limit: 2))
        // Exactly 24 hours apart is outside it, as it was before.
        XCTAssertNil(warning(at: 44, limit: 1))
        XCTAssertNotNil(warning(at: 43.9, limit: 1))
    }

    func testAnEditedDoseIsCheckedAgainstTheOthersAndNotItself() {
        dose(0)
        let second = dose(6)
        XCTAssertNil(warning(at: 6, gap: 4, limit: 2, besides: second))
        XCTAssertNotNil(warning(at: 2, gap: 4, besides: second))
        XCTAssertNil(warning(at: 7, gap: 4, besides: second), "Not against where it was")
        XCTAssertNotNil(warning(at: 7, gap: 4))
        XCTAssertNotNil(warning(at: -1, gap: 4), "Nor too close before another")
    }

    /// A dose's time says its day unless that is today, however few hours away it is.
    func testADoseTimeSaysItsDayUnlessToday() throws {
        let calendar = Calendar.current
        func at(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) throws -> Date {
            try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)))
        }
        func clock(_ date: Date) -> String { date.formatted(date: .omitted, time: .shortened) }
        let now = try at(2026, 12, 22, 0, 30)
        let today = try at(2026, 12, 22, 23), lastNight = try at(2026, 12, 21, 23, 50), next = try at(2026, 12, 23, 0, 10)
        XCTAssertEqual(DoseTime.words(today, now: now), clock(today))
        XCTAssertEqual(DoseTime.words(lastNight, now: now), clock(lastNight) + " yesterday")
        XCTAssertEqual(DoseTime.words(next, now: now), clock(next) + " tomorrow")
        let saturday = try at(2026, 12, 19, 22, 50), week = try at(2026, 12, 15, 22, 50), before = try at(2025, 12, 22, 9)
        XCTAssertEqual(DoseTime.words(saturday, now: now), clock(saturday) + " on " + saturday.formatted(.dateTime.weekday(.wide)))
        XCTAssertFalse(DoseTime.words(week, now: now).contains(week.formatted(.dateTime.weekday(.wide))), "A week ago is a date, not today's weekday")
        XCTAssertTrue(DoseTime.words(week, now: now).contains("15"))
        XCTAssertTrue(DoseTime.words(before, now: now).contains("2025"))
    }

    /// A log sheet asks before closing only when something in it has changed.
    func testALogSheetKnowsWhenSomethingHasChanged() {
        let opened = LogSheet.Filled(children: nil, times: [noon], numbers: [150, nil], ownAmounts: [:],
                                     words: ["", "Formula"], switches: [false])
        XCTAssertFalse(opened.differs(from: opened))
        func changed(_ change: (inout LogSheet.Filled) -> Void) -> Bool {
            var now = opened
            change(&now)
            return now.differs(from: opened)
        }
        XCTAssertTrue(changed { $0.numbers[0] = 160 })
        XCTAssertTrue(changed { $0.numbers[1] = 38.2 })
        XCTAssertTrue(changed { $0.words[0] = "Sleepy" })
        XCTAssertFalse(changed { $0.words[0] = "  " }, "Only a space")
        XCTAssertFalse(changed { $0.times[0] = noon.addingTimeInterval(-20) }, "Only its seconds")
        XCTAssertTrue(changed { $0.times[0] = noon.addingTimeInterval(-60) })
        XCTAssertTrue(changed { $0.switches[0] = true })
        XCTAssertTrue(changed { $0.ownAmounts = [NSManagedObjectIDWrapper(ollie): 90] })
        XCTAssertTrue(changed { $0.children = [NSManagedObjectIDWrapper(ollie)] })
    }

    func testAPumpSheetKnowsWhenSomethingHasChanged() {
        func filled(_ left: Double = 60, _ place: String = Pump.fridge, after seconds: TimeInterval = 0, _ note: String = "") -> PumpSheet.Filled {
            PumpSheet.Filled(left: left, right: 60, place: place, time: noon.addingTimeInterval(seconds), note: note)
        }
        XCTAssertEqual(filled(), filled(after: 20), "Only its seconds")
        XCTAssertEqual(filled(), filled(60, Pump.fridge, after: 0, " "), "Only a space")
        XCTAssertNotEqual(filled(), filled(70))
        XCTAssertNotEqual(filled(), filled(60, Pump.freezer))
        XCTAssertNotEqual(filled(), filled(after: -60))
        XCTAssertNotEqual(filled(), filled(60, Pump.fridge, after: 0, "Sleepy"))
    }

    func testAChildsDetailsKnowWhenSomethingHasChanged() {
        let opened = ChildDraft(child: ollie)
        XCTAssertEqual(opened, ChildDraft(child: ollie), "Opened again, nothing has changed")
        func changed(_ change: (inout ChildDraft) -> Void) -> Bool {
            var now = opened
            change(&now)
            return now != opened
        }
        XCTAssertTrue(changed { $0.name += "r" })
        XCTAssertTrue(changed { $0.birthDate = $0.birthDate.addingTimeInterval(-86_400) })
        XCTAssertTrue(changed { $0.colour += 1 })
        XCTAssertTrue(changed { $0.birthPlace = "Sydney" })
        XCTAssertTrue(changed { $0.weightKilograms = "3.4" })
    }

    /// This device's rules, put back after a test that changes families.
    private func keepingRules(_ body: () throws -> Void) rethrows {
        let keys = ["medicineGaps", "medicineLimits", "medicineRulesFamily", "medicineRulesAside"]
        let before = keys.map { UserDefaults.standard.object(forKey: $0) }
        keys.forEach(UserDefaults.standard.removeObject)
        defer { for (key, value) in zip(keys, before) { UserDefaults.standard.set(value, forKey: key) } }
        store.isSample = false
        defer { store.roleOverride = nil; store.isSample = true }
        try body()
    }

    func testOwnMedicineRulesAreNotTakenIntoAJoinedFamilyAndComeBack() throws {
        try keepingRules {
            store.syncMedicineRules()
            MedicineRules.adopt(gap: 6, limit: 3, forKey: "calpol")
            MedicineRules.adopt(gap: 8, limit: nil, forKey: "nurofen")
            let (family, _) = joinedFamily()
            store.roleOverride = .parent
            store.refreshRole()
            let theirs = Guide(context: store.context)
            store.place(theirs, with: family)
            theirs.id = UUID(); theirs.kindRaw = "medicine"; theirs.name = "Calpol"; theirs.key = "calpol"
            theirs.gapHours = 4; theirs.doseLimit = 4; theirs.updatedAt = .now; theirs.family = family
            store.persistence.save()
            store.syncMedicineRules()
            store.syncMedicineRules() // and nothing more the second time
            XCTAssertEqual((family.guides ?? []).compactMap(\.key), ["calpol"], "Nothing of ours added to theirs")
            XCTAssertEqual(theirs.gapHours, 4)
            XCTAssertEqual(MedicineRules.gap(for: "Calpol"), 4, "Theirs is checked while in their family")
            XCTAssertNil(MedicineRules.gap(for: "Nurofen"))
            // A rule set there as a parent is shared there.
            store.shareRule(name: "Piriton", gap: 5, limit: nil)
            store.syncMedicineRules()
            XCTAssertEqual(MedicineRules.gap(for: "Piriton"), 5)

            // Leaving: that family goes from this phone, and our own rules are back.
            for guide in family.guides ?? [] { store.context.delete(guide) }
            for child in family.children ?? [] { store.context.delete(child) }
            store.context.delete(family)
            store.persistence.save()
            store.syncMedicineRules()
            XCTAssertEqual(MedicineRules.gap(for: "Calpol"), 6)
            XCTAssertEqual(MedicineRules.limit(for: "Calpol"), 3)
            XCTAssertEqual(MedicineRules.gap(for: "Nurofen"), 8)
            XCTAssertNil(MedicineRules.limit(for: "Nurofen"))
            XCTAssertNil(MedicineRules.gap(for: "Piriton"), "Theirs stays theirs")
        }
    }

    /// A medicine's shared record, as if another phone had saved it.
    @discardableResult
    private func sharedRule(_ key: String, gap: Double, limit: Int16, at: Date, box: Bool = false, readAt: Date? = nil) -> Guide {
        let guide = Guide(context: store.context)
        store.place(guide, with: store.currentFamily())
        guide.id = UUID(); guide.kindRaw = "medicine"; guide.name = key.capitalized; guide.key = key
        guide.gapHours = gap; guide.doseLimit = limit; guide.updatedAt = at
        guide.photo = box ? Data([1, 2, 3]) : nil
        guide.readAt = box ? at : readAt
        guide.family = store.currentFamily()
        store.persistence.save()
        return guide
    }
    private var sharedRules: [Guide] { (store.currentFamily().guides ?? []).filter { !$0.isDeleted && $0.kindRaw == "medicine" } }

    /// A phone still holding an old gap sends it up before the family's newer one arrives. The newer one wins.
    func testAnOldCopyNeverReplacesANewerRuleOrItsBox() throws {
        try keepingRules {
            store.syncMedicineRules()
            MedicineRules.adopt(gap: 4, limit: 4, forKey: "calpol")
            store.syncMedicineRules()
            XCTAssertEqual(sharedRules.first?.gapHours, 4, "Still sent when the family has none")
            sharedRule("calpol", gap: 6, limit: 3, at: ago(minutes: 60), box: true)
            store.syncMedicineRules()
            XCTAssertEqual(sharedRules.count, 1)
            XCTAssertEqual(sharedRules.first?.gapHours, 6)
            XCTAssertNotNil(sharedRules.first?.photo, "The new box is kept")
            XCTAssertEqual(MedicineRules.gap(for: "Calpol"), 6)
            XCTAssertEqual(MedicineRules.limit(for: "Calpol"), 3)
        }
    }

    func testRemovingABoxWithItsRuleTakesBothForGood() throws {
        try keepingRules {
            store.syncMedicineRules()
            let guide = try XCTUnwrap(store.saveGuide(replacing: nil, kind: .medicine, name: "Calpol", strength: "120 mg", table: nil,
                                                      photo: Data([1]), gap: 4, limit: 4))
            XCTAssertNotNil(store.medicineBox(named: "Calpol"))
            store.removeBox(guide, keepingRule: false)
            store.syncMedicineRules()
            store.syncMedicineRules()
            XCTAssertNil(store.medicineBox(named: "Calpol"))
            XCTAssertNil(MedicineRules.gap(for: "Calpol"))
            XCTAssertNil(MedicineRules.limit(for: "Calpol"))
            XCTAssertEqual(sharedRules.map(\.gapHours), [0])
            // Another phone, away until now, sends up what it still had: a copy of its own, and an old record with a box.
            sharedRule("calpol", gap: 4, limit: 4, at: Date(timeIntervalSince1970: 0))
            sharedRule("calpol", gap: 4, limit: 4, at: ago(minutes: 60), box: true)
            store.syncMedicineRules()
            XCTAssertEqual(sharedRules.count, 1)
            XCTAssertNil(MedicineRules.gap(for: "Calpol"))
            XCTAssertNil(store.medicineBox(named: "Calpol"))
            // And one that still holds the rule drops it when the emptied record arrives.
            MedicineRules.adopt(gap: 4, limit: 4, forKey: "calpol")
            store.syncMedicineRules()
            XCTAssertNil(MedicineRules.gap(for: "Calpol"))
            // It can be set again.
            store.shareRule(name: "Calpol", gap: 5, limit: 3)
            store.syncMedicineRules()
            XCTAssertEqual(MedicineRules.gap(for: "Calpol"), 5)
        }
    }

    func testRemovingOnlyTheBoxKeepsTheRule() throws {
        try keepingRules {
            store.syncMedicineRules()
            let guide = try XCTUnwrap(store.saveGuide(replacing: nil, kind: .medicine, name: "Calpol", strength: nil, table: nil,
                                                      photo: Data([1]), gap: 4, limit: 3))
            store.removeBox(guide, keepingRule: true)
            store.syncMedicineRules()
            XCTAssertNil(store.medicineBox(named: "Calpol"))
            XCTAssertEqual(MedicineRules.gap(for: "Calpol"), 4)
            XCTAssertEqual(MedicineRules.limit(for: "Calpol"), 3)
            store.roleOverride = .helper
            store.refreshRole()
            store.removeBox(guide, keepingRule: false)
            XCTAssertEqual(guide.gapHours, 4, "A helper changes no rule")
        }
    }

    /// Where neither copy is known to be newer, the more careful one is kept, and a box is never lost to a rule alone.
    func testTwoCopiesOfOneMedicineSettleTheSameWay() throws {
        try keepingRules {
            store.syncMedicineRules()
            let unknown = Date(timeIntervalSince1970: 0)
            sharedRule("nurofen", gap: 6, limit: 4, at: unknown)
            sharedRule("nurofen", gap: 8, limit: 3, at: unknown)
            sharedRule("nurofen", gap: 6, limit: 3, at: unknown)
            sharedRule("calpol", gap: 4, limit: 4, at: ago(minutes: 60), box: true)
            sharedRule("calpol", gap: 6, limit: 4, at: ago(minutes: 5))
            store.syncMedicineRules()
            XCTAssertEqual(sharedRules.count, 2)
            XCTAssertEqual(MedicineRules.gap(for: "Nurofen"), 8)
            XCTAssertEqual(MedicineRules.limit(for: "Nurofen"), 3)
            XCTAssertEqual(MedicineRules.gap(for: "Calpol"), 6)
            XCTAssertNotNil(store.medicineBox(named: "Calpol")?.photo)
        }
    }

    /// The first run after the update, on a phone in either kind of family, loses no rule.
    func testRulesFromBeforeTheUpdateAreKept() throws {
        try keepingRules {
            MedicineRules.adopt(gap: 6, limit: 3, forKey: "calpol")
            store.syncMedicineRules()
            XCTAssertEqual(MedicineRules.gap(for: "Calpol"), 6)
            XCTAssertEqual(store.currentFamily().guides?.first?.gapHours, 6)
        }
        try keepingRules {
            MedicineRules.adopt(gap: 4, limit: nil, forKey: "theirs")
            MedicineRules.adopt(gap: 6, limit: 3, forKey: "ours")
            MedicineRules.turn(to: "joined", shared: ["theirs"])
            XCTAssertTrue(MedicineRules.familysOwn.isEmpty, "The family's own come from the family")
            MedicineRules.turn(to: "another", shared: [])
            MedicineRules.turn(to: MedicineRules.own, shared: [])
            XCTAssertEqual(MedicineRules.gap(for: "Ours"), 6)
            XCTAssertEqual(MedicineRules.limit(for: "Ours"), 3)
            XCTAssertNil(MedicineRules.gap(for: "Theirs"))
        }
    }

    /// A rule made up in the sample family stays there; one set for the real family is still sent.
    func testASampleRuleNeverReachesTheRealFamily() {
        let made = "Made up \(UUID().uuidString.prefix(6))", real = "Real \(UUID().uuidString.prefix(6))"
        let was = MedicineRules.inSample
        store.isSample = false
        MedicineRules.inSample = true
        defer {
            MedicineRules.adopt(gap: nil, limit: nil, forKey: MedicineRules.key(real))
            MedicineRules.inSample = was
            store.isSample = true
        }
        MedicineRules.adopt(gap: 6, limit: 3, forKey: MedicineRules.key(real)) // the real family's own copy
        MedicineRules.set(gap: 4, limit: 4, for: made)
        store.syncMedicineRules() // the real store, while the sample is on screen
        let guides = store.currentFamily().guides ?? []
        XCTAssertFalse(guides.contains { $0.key == MedicineRules.key(made) })
        let sent = guides.first { $0.key == MedicineRules.key(real) }
        XCTAssertEqual(sent?.gapHours, 6)
        XCTAssertEqual(sent?.doseLimit, 3)
    }

    func testAHelperCannotGoBackToABackup() throws {
        store.backups = shelf()
        store.logEach(.bottle, for: [ollie], amountML: 120)
        let copy = try XCTUnwrap(store.snapshot(reason: .manual))
        store.roleOverride = .helper
        store.refreshRole()
        XCTAssertFalse(store.restoreExactly(from: copy))
        XCTAssertTrue(store.restoreMissing(from: copy).isNothing)
    }

    // MARK: Import

    private func exportFiles() -> [(name: String, data: Data)] {
        [("Ollie B. Test_formula.csv", Data("\u{FEFF}Baby,Time,Amount (ml),Note\nOllie B. Test,\"22/06/2025, 07:30\",120\nOllie B. Test,\"02/06/2025, 19:15\",150,\"Took it slowly, then all\"\n".utf8)),
         ("Ollie B. Test_sleep.csv", Data("Baby,Time,Duration(minutes),Note\nOllie B. Test,\"21/06/2025, 12:25\",114\n".utf8)),
         ("Ollie B. Test_diaper.csv", Data("Baby,Time,Status,Note\nOllie B. Test,\"22/06/2025, 09:53\",Mixed\n".utf8)),
         ("Ollie B. Test_growth.csv", Data("Baby,Time,Length (cm),Weight (kg),Head size (cm),Note\nOllie B. Test,\"02/04/2025, 17:01\",73,9.17,45\n".utf8)),
         ("pump.csv", Data("Time,Start Side,Left duration (min),Right duration (min),Total Duration (min),Left amount (ml),Right amount (ml),Total amount (ml),Note\n\"13/05/2024, 01:30\",Right,10,10,20,,,\n".utf8))]
    }

    func testAnExportIsReadIntoTheRightKindsAndDates() {
        let reading = Importer.read(files: exportFiles())
        XCTAssertEqual(reading.babies, ["Ollie B. Test"])
        XCTAssertEqual(reading.count(.bottle), 2)
        XCTAssertEqual(reading.count(.sleep), 1)
        XCTAssertEqual(reading.count(.nappy), 1)
        XCTAssertEqual(reading.count(.weight), 1)
        XCTAssertEqual(reading.count(.pump), 0)
        XCTAssertTrue(reading.leftOut.contains("1 pumping sessions with no amount."))
        // 22/06 can only be the 22nd of June: the file settles day-first by itself.
        let bottle = reading.drafts.last { $0.kind == .bottle }
        let parts = Calendar.current.dateComponents([.day, .month, .hour, .minute], from: bottle?.start ?? .distantPast)
        XCTAssertEqual([parts.day, parts.month, parts.hour, parts.minute], [22, 6, 7, 30])
        XCTAssertEqual(reading.drafts.first { $0.note != nil && $0.kind == .bottle }?.note, "Took it slowly, then all")
        let weight = reading.drafts.first { $0.kind == .weight }
        XCTAssertEqual(weight?.value ?? 0, 9170, accuracy: 0.5)
        XCTAssertEqual(weight?.note, "Length 73 cm · Head 45 cm")
        XCTAssertEqual(reading.drafts.first { $0.kind == .nappy }?.detail, "Both")
        let sleep = reading.drafts.first { $0.kind == .sleep }
        XCTAssertEqual(sleep?.end?.timeIntervalSince(sleep?.start ?? .now), 114 * 60)
    }

    func testImportingTwiceAddsNothingTwiceAndCanBeUndone() {
        store.backups = shelf()
        let logged = store.logEach(.nappy, for: [ollie], detail: "Wet")[0]
        let reading = Importer.read(files: exportFiles())
        let first = store.importDrafts(reading.drafts, children: ["Ollie B. Test": ollie])
        XCTAssertEqual(first.added, 5)
        let second = store.importDrafts(reading.drafts, children: ["Ollie B. Test": ollie])
        XCTAssertEqual(second.added, 0)
        XCTAssertEqual(second.repeats, 5)
        XCTAssertEqual(store.undoImport(batch: first.batch), 5)
        XCTAssertTrue(logged.isLive, "What was logged here is not touched")
        XCTAssertEqual(store.currentFamily().events?.count, 1)
    }

    func testADeletedImportedEntryStaysDeletedWhenTheFileIsImportedAgain() {
        store.backups = shelf()
        let reading = Importer.read(files: exportFiles())
        let first = store.importDrafts(reading.drafts, children: ["Ollie B. Test": ollie])
        let nappy = (store.currentFamily().events ?? []).first { $0.kind == .nappy }!
        store.delete(nappy)
        XCTAssertEqual(store.currentFamily().events?.count, 4)
        XCTAssertEqual(store.importedCount(batch: first.batch), 4)
        let second = store.importDrafts(reading.drafts, children: ["Ollie B. Test": ollie])
        XCTAssertEqual([second.added, second.repeats, second.removed], [0, 4, 1])
        // Bringing it back from Recently deleted takes the mark away, and leaves one entry, not two.
        if let copy = store.justDeleted { _ = store.restore(copy) }
        XCTAssertEqual(store.currentFamily().events?.count, 5)
        let third = store.importDrafts(reading.drafts, children: ["Ollie B. Test": ollie])
        XCTAssertEqual([third.added, third.removed], [0, 0])
    }

    func testTwoCopiesOfAnImportedEntryBecomeOne() {
        store.backups = shelf()
        let reading = Importer.read(files: exportFiles())
        store.importDrafts(reading.drafts, children: ["Ollie B. Test": ollie])
        let family = store.currentFamily()
        // What another phone's import of the same file looks like once it arrives: the same ids again.
        var ids = Set<UUID>()
        for event in family.events ?? [] {
            let copy = Event(context: store.context)
            copy.id = event.id
            copy.kind = event.kind
            copy.startedAt = event.startedAt
            copy.createdAt = Date.now.addingTimeInterval(60)
            copy.loggedByID = "import-other"
            copy.family = family
            copy.children = event.children
            ids.insert(event.id!)
        }
        try? store.context.save()
        XCTAssertEqual(family.events?.count, 10)
        store.mergeCopies(of: ids)
        XCTAssertEqual(family.events?.count, 5)
        XCTAssertFalse((family.events ?? []).contains { $0.loggedByID == "import-other" }, "The copy made first is the one kept")
    }

    func testAnOverlappingSleepIsFoundAndLeftOutUnlessKept() {
        store.backups = shelf()
        let nap = store.logEach(.sleep, for: [ollie], at: ago(minutes: 180), end: ago(minutes: 90))[0]
        let bottle = store.logEach(.bottle, for: [ollie], at: ago(minutes: 60), amountML: 120)[0]
        let drafts = [
            // The same nap, entered in the other app eight minutes later.
            Importer.Draft(baby: "Ollie", kind: .sleep, start: ago(minutes: 172), end: ago(minutes: 95)),
            // A bottle six minutes after the one here, and one an hour later.
            Importer.Draft(baby: "Ollie", kind: .bottle, start: ago(minutes: 54), amountML: 110),
            Importer.Draft(baby: "Ollie", kind: .bottle, start: ago(minutes: 5), amountML: 90),
            // Another day's nap, and a nappy at the same time as the nap here: neither overlaps.
            Importer.Draft(baby: "Ollie", kind: .sleep, start: ago(minutes: 1620), end: ago(minutes: 1530)),
            Importer.Draft(baby: "Ollie", kind: .nappy, start: ago(minutes: 170), detail: "Wet"),
        ]
        let found = store.overlaps(in: drafts, children: ["Ollie": ollie])
        XCTAssertEqual(found.map(\.index), [1, 0], "Newest first")
        XCTAssertEqual(found.map(\.existing), [bottle, nap])

        // Left out by default: only the other three come in, and what was here is as it was.
        let out = Set(found.map(\.index))
        let rest = drafts.enumerated().filter { !out.contains($0.offset) }.map(\.element)
        XCTAssertEqual(store.importDrafts(rest, children: ["Ollie": ollie]).added, 3)
        XCTAssertEqual(store.currentFamily().events?.count, 5)
        XCTAssertEqual(nap.endedAt, store.activeSleep(for: ollie) == nil ? nap.endedAt : nil)

        // Kept when chosen: the overlapping two come in beside the ones here.
        XCTAssertEqual(store.importDrafts(drafts, children: ["Ollie": ollie]).added, 2)
        XCTAssertEqual(store.currentFamily().events?.count, 7)
    }

    func testAnExactRepeatIsNotListedAsAnOverlap() {
        store.backups = shelf()
        let drafts = [Importer.Draft(baby: "Ollie", kind: .sleep, start: ago(minutes: 180), end: ago(minutes: 90))]
        XCTAssertTrue(store.overlaps(in: drafts, children: ["Ollie": ollie]).isEmpty)
        store.importDrafts(drafts, children: ["Ollie": ollie])
        // Imported before: the import skips it by itself, so there is nothing to ask about.
        XCTAssertTrue(store.overlaps(in: drafts, children: ["Ollie": ollie]).isEmpty)
        // Logged here in the same minute: the same.
        let logged = store.logEach(.bottle, for: [ollie], at: ago(minutes: 30), amountML: 100)[0]
        let same = [Importer.Draft(baby: "Ollie", kind: .bottle, start: logged.startedAt!.addingTimeInterval(20), amountML: 100)]
        XCTAssertTrue(store.overlaps(in: same, children: ["Ollie": ollie]).isEmpty)
    }

    // MARK: Patterns

    /// Builds days of entries quickly, through the importer, for a child born `born` days ago.
    private func days(_ build: (Int, Date) -> [Importer.Draft]) -> [Importer.Draft] {
        let today = Calendar.current.startOfDay(for: .now)
        return (1...300).flatMap { back in build(back, Calendar.current.date(byAdding: .day, value: -back, to: today)!) }
    }

    private func at(_ day: Date, _ hour: Int, _ minute: Int = 0) -> Date {
        Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: day)!
    }

    func testPatternsFindASteadyBedtimeTheEndOfNightBottlesAndFewerNaps() {
        store.backups = shelf()
        let baby = store.addChild(name: "Ivy", birthDate: Date.now.addingTimeInterval(-300 * 86_400), colourIndex: 1, feeding: .bottle)
        let drafts = days { back, day in
            let young = back > 150
            // Bedtime moves about while young, then settles around 19:40.
            let bed = young ? at(day, 21, 0).addingTimeInterval(Double((back % 7) * 25) * 60) : at(day, 19, 35 + (back % 3) * 5)
            var list = [Importer.Draft(baby: "Ivy", kind: .sleep, start: bed, end: bed.addingTimeInterval(10 * 3600))]
            list.append(.init(baby: "Ivy", kind: .sleep, start: at(day, 13), end: at(day, 14, 30)))
            if young { list.append(.init(baby: "Ivy", kind: .sleep, start: at(day, 9, 30), end: at(day, 10, 30))) }
            for hour in [7, 12, 17] { list.append(.init(baby: "Ivy", kind: .bottle, start: at(day, hour), amountML: 150)) }
            if young { list.append(.init(baby: "Ivy", kind: .bottle, start: at(day, 2), amountML: 120)) }
            return list
        }
        store.importDrafts(drafts, children: ["Ivy": baby])
        let p = Patterns.make(child: baby)
        XCTAssertGreaterThan(p.months.count, 6)
        let texts = p.changes.map(\.text)
        XCTAssertTrue(texts.contains { $0.hasPrefix("Since ") && $0.contains("bedtime has usually been around") }, "\(texts)")
        XCTAssertTrue(texts.contains { $0.hasPrefix("The last bottle logged between 22:00 and 05:00 was at") }, "\(texts)")
        XCTAssertTrue(texts.contains { $0.contains("most days had 1 nap. Before that, most had 2.") }, "\(texts)")
        XCTAssertNil(p.prompt)
    }

    func testABedtimeThatMovesLaterIsPointedOut() {
        store.backups = shelf()
        let baby = store.addChild(name: "Ivy", birthDate: Date.now.addingTimeInterval(-200 * 86_400), colourIndex: 1, feeding: .bottle)
        let drafts = days { back, day in
            guard back <= 28 else { return [] }
            let bed = back <= 14 ? at(day, 20, 45) : at(day, 19, 40)
            return [.init(baby: "Ivy", kind: .sleep, start: bed, end: bed.addingTimeInterval(9 * 3600))]
        }
        store.importDrafts(drafts, children: ["Ivy": baby])
        let prompt = Patterns.make(child: baby).prompt
        XCTAssertEqual(prompt, "Bedtimes in the last 2 weeks were about 1h 05m later than in the 2 weeks before.")
    }

    func testPatternsSayNothingWithTooLittleLogged() {
        store.logEach(.bottle, for: [ollie], amountML: 120)
        let p = Patterns.make(child: ollie)
        XCTAssertTrue(p.months.isEmpty)
        XCTAssertEqual(p.bestMonthDays, 1, "One day with entries counts towards the five")
    }

    // MARK: Joining with children of your own

    /// A family as if it had arrived from someone else's iCloud, in the shared store.
    private func joinedFamily() -> (Family, Child) {
        let shared = store.persistence.sharedStore!
        let family = Family(context: store.context)
        store.context.assign(family, to: shared)
        family.id = UUID()
        family.name = "Their family"
        family.createdAt = .now
        let child = Child(context: store.context)
        store.context.assign(child, to: shared)
        child.id = UUID()
        child.name = "Bea"
        child.birthDate = Date.now.addingTimeInterval(-400 * 86_400)
        child.createdAt = .now
        child.family = family
        store.persistence.save()
        return (family, child)
    }

    func testAJoinedFamilyIsShownAloneAndOwnChildrenCanBeBroughtIn() throws {
        store.isSample = false
        store.backups = shelf()
        defer { store.isSample = true }
        store.logEach(.bottle, for: [ollie], amountML: 120)
        let (family, bea) = joinedFamily()
        XCTAssertEqual(store.existingFamily(), family)
        XCTAssertEqual(store.onScreen([ollie, bea]), [bea], "Only the family on screen")
        XCTAssertEqual(store.ownChildrenBesideJoined.map(\.displayName), ["Ollie"])
        let moved = store.bringOwnChildrenIn()
        XCTAssertEqual(moved.children, 1)
        XCTAssertEqual(moved.entries, 1)
        XCTAssertTrue(store.ownChildrenBesideJoined.isEmpty)
        let names = (family.children ?? []).map(\.displayName).sorted()
        XCTAssertEqual(names, ["Bea", "Ollie"])
        let ollieNow = try XCTUnwrap(family.children?.first { $0.displayName == "Ollie" })
        XCTAssertEqual(ollieNow.objectID.persistentStore, store.persistence.sharedStore, "Saved where the family lives")
        XCTAssertEqual(ollieNow.events?.count, 1)
        XCTAssertTrue(store.backups.entries.contains { $0.reason == BackupReason.beforeBringingIn.rawValue })
    }

    /// Build 12 stopped on Insights: a sleep with a waking, asked about a day before it began, made an interval
    /// that ran backwards.
    func testASleepWithAWakingIsSafeToAskAboutAnyWindow() throws {
        let child = store.addChild(name: "Bea", birthDate: .now.addingTimeInterval(-200 * 86400), colourIndex: 0)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let sleep = Event(context: store.context)
        sleep.kindRaw = EventKind.sleep.rawValue
        sleep.startedAt = start
        sleep.endedAt = start.addingTimeInterval(8 * 3600)
        sleep.children = [child]
        sleep.addWaking(from: start.addingTimeInterval(3 * 3600), to: start.addingTimeInterval(3.5 * 3600))
        // A waking logged after the sleep was later given an earlier end.
        sleep.addWaking(from: start.addingTimeInterval(9 * 3600), to: start.addingTimeInterval(9.2 * 3600))
        // The day before it began, the sleep itself, and the day after.
        XCTAssertEqual(sleep.asleepSeconds(from: start.addingTimeInterval(-86400), to: start.addingTimeInterval(-3600)), 0)
        XCTAssertEqual(sleep.asleepSeconds(from: start, to: start.addingTimeInterval(8 * 3600)), 7.5 * 3600, accuracy: 1)
        XCTAssertEqual(sleep.asleepSeconds(from: start.addingTimeInterval(86400), to: start.addingTimeInterval(2 * 86400)), 0)
        // An end before the start.
        sleep.endedAt = start.addingTimeInterval(-600)
        XCTAssertEqual(sleep.asleepPieces().count, 0)
    }

    /// Play and potty stamps wait for a child of 18 months (review 2C6).
    func testPlayWaitsForAChildOfEighteenMonths() {
        XCTAssertFalse(ollie.oldEnoughToPlay)
        let bea = store.addChild(name: "Bea", birthDate: Date.now.addingTimeInterval(-900 * 86_400), colourIndex: 1)
        XCTAssertTrue(bea.oldEnoughToPlay)
        ollie.pottyTraining = true
        XCTAssertTrue(ollie.oldEnoughToPlay)
        ollie.pottyTraining = false
        ollie.birthDate = nil
        XCTAssertTrue(ollie.oldEnoughToPlay)
    }

    /// Reminders tried on the sample family never touch the real ones.
    func testSampleRemindersAreKeptApart() {
        let before = UserDefaults.standard.data(forKey: "reminders")
        defer { UserDefaults.standard.set(before, forKey: "reminders") }
        let mine = Reminder(kind: .feed, childID: "real")
        UserDefaults.standard.set(try? JSONEncoder().encode([mine]), forKey: "reminders")
        let kept = UserDefaults.standard.data(forKey: "reminders")
        let reminders = ReminderStore()
        reminders.showSample(true)
        XCTAssertTrue(reminders.reminders.isEmpty)
        reminders.save(Reminder(kind: .potty, childID: "sample"))
        XCTAssertEqual(reminders.reminders.map(\.childID), ["sample"])
        reminders.delete(mine)
        XCTAssertEqual(UserDefaults.standard.data(forKey: "reminders"), kept)
        reminders.showSample(false)
        XCTAssertEqual(reminders.reminders.map(\.id), [mine.id])
    }

    /// An imported entry that was deleted and then brought back from a backup stays.
    func testAnImportedEntryBroughtBackFromABackupStays() throws {
        let event = try XCTUnwrap(store.logEach(.nappy, for: [ollie], detail: "Wet").first)
        event.loggedByID = FamilyStore.importPrefix + "test"
        let id = try XCTUnwrap(event.id)
        let copy = try XCTUnwrap(store.snapshot(reason: .daily))
        store.delete(event)
        XCTAssertEqual(store.currentFamily().events?.count, 0)
        XCTAssertEqual(store.restoreMissing(from: copy).entries, 1)
        store.mergeCopies(of: [id]) // as happens whenever entries arrive
        XCTAssertEqual(store.currentFamily().events?.compactMap(\.id), [id])
        XCTAssertTrue(store.restoreMissing(from: copy).isNothing)
    }

    /// Deleting everything leaves no medicine rules for the next family on this phone.
    func testDeletingEverythingForgetsMedicineRules() {
        let was = MedicineRules.inSample
        MedicineRules.inSample = true // never this device's own rules
        defer { MedicineRules.inSample = was }
        MedicineRules.set(gap: 4, limit: 4, for: "Test syrup")
        XCTAssertEqual(MedicineRules.gap(for: "Test syrup"), 4)
        XCTAssertTrue(store.deleteEverything())
        XCTAssertTrue(MedicineRules.names.isEmpty)
    }

    /// Recently deleted keeps only what still has a child to come back to.
    func testRecentlyDeletedForgetsEntriesWithNoChildLeft() throws {
        let bea = store.addChild(name: "Bea", birthDate: ago(minutes: 1_300_000), colourIndex: 1, feeding: .both)
        let his = DeletedEntry(try XCTUnwrap(store.logEach(.nappy, for: [ollie], detail: "Wet").first))
        let hers = DeletedEntry(try XCTUnwrap(store.logEach(.nappy, for: [bea], detail: "Wet").first))
        XCTAssertEqual(RecentlyDeleted.kept([his, hers], children: [try XCTUnwrap(bea.id)]), [hers])
        XCTAssertEqual(RecentlyDeleted.kept([his, hers], children: []), [])
    }

    /// An entry and a rule filed apart from their family are found, and put back with everything in them the same.
    func testRecordsFiledApartFromTheFamilyAreFoundAndPutBack() throws {
        let persistence = Persistence(scratch: true)
        let store = FamilyStore(persistence: persistence)
        let child = store.addChild(name: "Ollie", birthDate: .now.addingTimeInterval(-150 * 86_400), colourIndex: 1)
        let fine = try XCTUnwrap(store.logEach(.nappy, for: [child], detail: "Wet").first)
        let apart = try XCTUnwrap(store.logEach(.bottle, for: [child], amountML: 120, note: "Warm").first)
        let unsent = try XCTUnwrap(store.logEach(.nappy, for: [child], detail: "Dirty").first)
        store.shareRule(name: "Panadol", gap: 4, limit: 4)
        let family = store.currentFamily()
        let rule = try XCTUnwrap(family.guides?.first)
        let url = try XCTUnwrap(persistence.privateStore?.url)

        // Core Data's own notes, as it makes them when iCloud is on.
        var db: OpaquePointer?
        XCTAssertEqual(sqlite3_open(url.path, &db), SQLITE_OK)
        func run(_ sql: String) { XCTAssertEqual(sqlite3_exec(db, sql, nil, nil, nil), SQLITE_OK, String(cString: sqlite3_errmsg(db))) }
        run("CREATE TABLE ANSCKRECORDMETADATA (Z_PK INTEGER PRIMARY KEY, ZENTITYID INTEGER, ZENTITYPK INTEGER, ZRECORDZONE INTEGER)")
        run("CREATE TABLE ANSCKRECORDZONEMETADATA (Z_PK INTEGER PRIMARY KEY, ZCKRECORDZONENAME VARCHAR, ZCKOWNERNAME VARCHAR)")
        run("CREATE TABLE ANSCKMETADATAENTRY (Z_PK INTEGER PRIMARY KEY, ZBOOLVALUENUM INTEGER, ZKEY VARCHAR, ZSTRINGVALUE VARCHAR)")
        run("INSERT INTO ANSCKRECORDZONEMETADATA VALUES (1, 'com.apple.coredata.cloudkit.zone', '__defaultOwner__'), (2, 'com.apple.coredata.cloudkit.share.ABCD', '__defaultOwner__')")
        for (object, zone) in [(family, 2), (child, 2), (fine, 2), (apart, 1), (rule, 1)] as [(NSManagedObject, Int)] {
            let row = object.objectID.uriRepresentation().lastPathComponent.dropFirst()
            run("INSERT INTO ANSCKRECORDMETADATA (ZENTITYID, ZENTITYPK, ZRECORDZONE) SELECT Z_ENT, \(row), \(zone) FROM Z_PRIMARYKEY WHERE Z_NAME = '\(object.entity.name!)'")
        }
        sqlite3_close(db)

        let filing = try XCTUnwrap(Filing(url: url))
        XCTAssertEqual(filing.zone(of: fine.objectID)?.short, "family ABCD")
        XCTAssertNil(filing.zone(of: unsent.objectID))
        let found = store.misfiled(in: filing)
        XCTAssertEqual(Set(found.map(\.objectID)), [apart.objectID, rule.objectID])

        func values(_ object: NSManagedObject) -> NSDictionary {
            object.dictionaryWithValues(forKeys: Array(object.entity.attributesByName.keys)) as NSDictionary
        }
        let before = (values(apart), values(rule), apart.id, rule.id)
        try store.refile(found)
        let event = try XCTUnwrap(family.events?.first { $0.id == before.2 })
        let guide = try XCTUnwrap(family.guides?.first { $0.id == before.3 })
        XCTAssertEqual(values(event), before.0)
        XCTAssertEqual(values(guide), before.1)
        XCTAssertEqual(event.children, [child])
        XCTAssertEqual(family.events?.count, 3)
        XCTAssertEqual(family.guides?.count, 1)
        XCTAssertNil(filing.zone(of: event.objectID), "a fresh record, not filed anywhere yet")
        XCTAssertNil(filing.zone(of: guide.objectID))
        XCTAssertTrue(store.misfiled(in: try XCTUnwrap(Filing(url: url))).isEmpty)
    }

    // MARK: The same thing logged by two people

    func testTheSameEntryFromTwoPeopleBecomesOne() throws {
        store.authorOverride = "Robin"
        let theirs = store.logEach(.nappy, for: [ollie], detail: "Wet")[0]
        store.authorOverride = "Alex"
        let mine = store.logEach(.nappy, for: [ollie], detail: "Wet")[0]
        // Robin's phone hears of Alex's: Robin logged first, so Robin's phone leaves both alone.
        store.authorOverride = "Robin"
        XCTAssertEqual(store.mergeTwins(of: [try XCTUnwrap(mine.id)]), 0)
        // Alex's phone hears of Robin's: Alex logged second without having seen it, so Alex's goes.
        store.authorOverride = "Alex"
        XCTAssertEqual(store.mergeTwins(of: [try XCTUnwrap(theirs.id)]), 1)
        XCTAssertFalse(mine.isLive)
        XCTAssertTrue(theirs.isLive)
        XCTAssertEqual(theirs.loggedBy, "Robin and Alex")
        XCTAssertEqual((ollie.events ?? []).filter { $0.kind == .nappy && $0.isLive }.count, 1)
    }

    func testTwoIdenticalDosesAreNeverMergedOnlyFlagged() throws {
        for kind in [EventKind.medicine, .vaccination] {
            store.authorOverride = "Robin"
            let theirs = store.logEach(kind, for: [ollie], detail: "Paracetamol", dose: kind == .medicine ? "2.5 ml" : nil)[0]
            store.authorOverride = "Alex"
            let mine = store.logEach(kind, for: [ollie], detail: "Paracetamol", dose: kind == .medicine ? "2.5 ml" : nil)[0]
            XCTAssertTrue(mine.isSame(as: theirs), "alike in every detail")
            XCTAssertEqual(store.mergeTwins(of: [try XCTUnwrap(theirs.id)]), 0, "two may really have been given")
            XCTAssertTrue(mine.isLive)
            XCTAssertTrue(theirs.isLive)
            XCTAssertEqual(theirs.loggedBy, "Robin")
            XCTAssertEqual(store.possiblePairs(in: [mine, theirs]).count, 1, "History asks about them")
        }
    }

    func testEntriesThatDifferAreKeptAndAskedAbout() throws {
        store.authorOverride = "Robin"
        let wet = store.logEach(.nappy, for: [ollie], detail: "Wet")[0]
        let bath = store.logEach(.care, for: [ollie], detail: "bath")[0]
        store.authorOverride = "Alex"
        let dirty = store.logEach(.nappy, for: [ollie], detail: "Dirty")[0]
        let teeth = store.logEach(.care, for: [ollie], detail: "brushing")[0]
        XCTAssertEqual(store.mergeTwins(of: Set([wet, bath].compactMap(\.id))), 0)
        // The two nappies may be one; a bath and brushing teeth are two different things.
        let pairs = store.possiblePairs(in: [wet, bath, dirty, teeth])
        XCTAssertEqual(pairs.count, 1)
        XCTAssertEqual(Set([pairs[0].first, pairs[0].second]), Set([wet, dirty]))
        store.keepBoth(wet, dirty)
        XCTAssertTrue(store.possiblePairs(in: [wet, bath, dirty, teeth]).isEmpty)
        UserDefaults.standard.removeObject(forKey: "keptApartPairs")
    }

    func testSavingAsksWhenTheSameThingWasJustLogged() {
        store.authorOverride = "Robin"
        store.logEach(.nappy, for: [ollie], at: ago(minutes: 3), detail: "Wet")
        store.logEach(.care, for: [ollie], at: ago(minutes: 3), detail: "bath")
        store.logEach(.potty, for: [ollie], at: ago(minutes: 20), detail: "Wee")
        store.authorOverride = "Alex"
        XCTAssertEqual(store.loggedTwiceQuestion(.nappy, for: [ollie], at: .now)?.hasPrefix("Robin logged"), true)
        XCTAssertNotNil(store.loggedTwiceQuestion(.care, subject: "Bath", for: [ollie], at: .now))
        XCTAssertNil(store.loggedTwiceQuestion(.care, subject: "brushing", for: [ollie], at: .now))
        XCTAssertNil(store.loggedTwiceQuestion(.potty, for: [ollie], at: .now), "twenty minutes ago is another time")
        XCTAssertNil(store.loggedTwiceQuestion(.sleep, for: [ollie], at: .now), "a sleep has its own check")
    }

    func testEditingASleepDropsAWakingLeftOutsideIt() {
        let sleep = store.log(.sleep, for: [ollie], at: ago(minutes: 300), end: ago(minutes: 20))
        sleep.addWaking(from: ago(minutes: 200), to: ago(minutes: 170))
        sleep.addWaking(from: ago(minutes: 90), to: ago(minutes: 80))
        sleep.startedAt = ago(minutes: 120)
        sleep.keepWakingsInside()
        XCTAssertEqual(sleep.wakingIntervals.count, 1, "the earlier waking is before the sleep now begins")
        XCTAssertEqual(sleep.wokeText, "Woke once")
        sleep.endedAt = ago(minutes: 100)
        sleep.keepWakingsInside()
        XCTAssertNil(sleep.wokeText)
        XCTAssertNil(sleep.wakings)
    }

    func testABreastfeedEnteredByHandNeverEndsAfterNow() {
        let now = Date.now
        XCTAssertEqual(Event.feedStart(at: now, minutes: 10, now: now), now.addingTimeInterval(-600), "entered at now, it has just finished")
        XCTAssertEqual(Event.feedStart(at: now.addingTimeInterval(-240), minutes: 10, now: now), now.addingTimeInterval(-600))
        let earlier = now.addingTimeInterval(-7200)
        XCTAssertEqual(Event.feedStart(at: earlier, minutes: 10, now: now), earlier, "a time well back is when it began")
    }

    /// Both sets of plates are on the shelf, and a food keeps its own however it was typed.
    func testFoodsUseBothSetsOfPlates() {
        let foods = ["Sweet potato", "Avocado", "Banana", "Pumpkin", "Carrot", "Porridge", "Pear"]
        let patterns = foods.map { FoodPlate.pattern(for: $0) }
        XCTAssertTrue(patterns.contains { $0 != nil })
        XCTAssertTrue(patterns.contains { $0 == nil })
        XCTAssertTrue(patterns.allSatisfy { (0..<5).contains($0 ?? 0) })
        XCTAssertEqual(patterns, foods.map { FoodPlate.pattern(for: $0.uppercased()) })
    }
}
