import CoreData
import XCTest
@testable import Puggle

/// The family's plus: what "Both" offers, and who an entry from the sheet is for.
@MainActor
final class FamilyPlusTests: XCTestCase {
    private var store: FamilyStore!
    private var bea: Child!
    private var ollie: Child!
    private var kit: Child!

    override func setUp() async throws {
        store = FamilyStore(persistence: Persistence(inMemory: true))
        store.isSample = true
        bea = store.addChild(name: "Bea", birthDate: Date.now.addingTimeInterval(-900 * 86_400), colourIndex: 1, feeding: .neither)
        ollie = store.addChild(name: "Ollie", birthDate: Date.now.addingTimeInterval(-150 * 86_400), colourIndex: 0, feeding: .both)
        // Ollie's twin, born the same day.
        kit = store.addChild(name: "Kit", birthDate: ollie.birthDate!, colourIndex: 2, feeding: .both)
    }

    private let oneChilds: [EventKind] = [.medicine, .vaccination, .temperature, .weight]

    func testBothNeverOffersAMedicineAVaccinationOrAReading() {
        for children in [[bea!, ollie!], [ollie!, kit!], [bea!, ollie!, kit!]] {
            let kinds = ChildActions.kinds(shared: children)
            for kind in oneChilds { XCTAssertFalse(kinds.contains(kind), "\(kind)") }
            XCTAssertTrue(kinds.contains(.nappy))
            XCTAssertTrue(kinds.contains(.note))
        }
    }

    func testOneChildStillHasThem() {
        for child in [bea!, ollie!, kit!] {
            let kinds = ChildActions.kinds(for: child, facts: [])
            // Weight is offered until two, so not for Bea.
            for kind in oneChilds where child.uses(kind) { XCTAssertTrue(kinds.contains(kind), "\(kind)") }
            XCTAssertTrue(kinds.contains(.medicine))
            XCTAssertTrue(kinds.contains(.temperature))
        }
        XCTAssertTrue(ChildActions.kinds(for: ollie, facts: []).contains(.weight))
    }

    func testBothOffersOnlyWhatEveryChildUses() {
        // Bea is past bottles; the twins both have them.
        XCTAssertFalse(ChildActions.kinds(shared: [bea, ollie]).contains(.bottle))
        XCTAssertTrue(ChildActions.kinds(shared: [ollie, kit]).contains(.bottle))
    }

    func testWhatIsOneChildsIsNeverForMoreThanOneChildFromTheSheet() {
        let families: [[Child]] = [[bea, ollie], [ollie, kit], [bea, ollie, kit]]
        for kind in oneChilds {
            for children in families {
                // Under Both, whoever was chosen before: nobody, so nothing opens.
                for chosen in children.map(Optional.some) + [nil] {
                    XCTAssertTrue(FamilyLogSheet.people(for: kind, chosen: chosen, all: true, children: children).isEmpty)
                    XCTAssertLessThanOrEqual(FamilyLogSheet.people(for: kind, chosen: chosen, all: false, children: children).count, 1)
                }
                XCTAssertEqual(FamilyLogSheet.people(for: kind, chosen: ollie, all: false, children: children), [ollie])
            }
        }
    }

    func testOtherKindsUnderBothAreForEveryChild() {
        XCTAssertEqual(FamilyLogSheet.people(for: .nappy, chosen: bea, all: true, children: [bea, ollie]), [bea, ollie])
        XCTAssertEqual(FamilyLogSheet.people(for: .nappy, chosen: bea, all: false, children: [bea, ollie]), [bea])
        XCTAssertTrue(FamilyLogSheet.people(for: .nappy, chosen: nil, all: false, children: [bea, ollie]).isEmpty)
    }
}
