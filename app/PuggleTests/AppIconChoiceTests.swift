import XCTest
@testable import Puggle

final class AppIconChoiceTests: XCTestCase {
    private let small = "com.tomgarton.puggle.tip.small"
    private let huge = "com.tomgarton.puggle.tip.huge"

    func testNoTipOpensOnlyTheIconEveryoneHas() {
        let open = AppIconChoice.allCases.filter { $0.isOpen(given: []) }
        XCTAssertEqual(open, [.wattle])
    }

    func testAnyTipOpensEveryIconButCosmos() {
        let shut = AppIconChoice.allCases.filter { !$0.isOpen(given: [small]) }
        XCTAssertEqual(shut, [.cosmos])
    }

    func testTheLargestTipOpensCosmosToo() {
        XCTAssertTrue(AppIconChoice.allCases.allSatisfy { $0.isOpen(given: [huge]) })
    }

    func testEveryIconHasItsPictureAndOnlyTheFirstIsNoAlternate() {
        XCTAssertEqual(AppIconChoice.allCases.count, 16)
        XCTAssertEqual(AppIconChoice.allCases.filter { $0.alternateName == nil }, [.wattle])
        for icon in AppIconChoice.allCases {
            XCTAssertNotNil(UIImage(named: "IconChoice-\(icon.rawValue)"), icon.rawValue)
        }
    }
}
