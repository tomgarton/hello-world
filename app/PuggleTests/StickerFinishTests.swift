import XCTest
@testable import Puggle

final class StickerFinishTests: XCTestCase {
    func testTheFinishGoesByTheKindOfMoment() {
        XCTAssertEqual(StickerFinish.milestone("First smile"), .holo)
        XCTAssertEqual(StickerFinish.milestone("First steps"), .holo)
        XCTAssertEqual(StickerFinish.milestone("Waved at Nan"), .holo)
        XCTAssertEqual(StickerFinish.milestone("First food"), .glitter)
        XCTAssertEqual(StickerFinish.milestone("First tooth"), .glitter)
        XCTAssertEqual(StickerFinish.milestone("Slept through"), .glitter)
        XCTAssertEqual(StickerFinish.milestone("First birthday"), .cosmos)
        XCTAssertEqual(StickerFinish.milestone("The day Ollie was born"), .cosmos)
    }

    func testAPictureGivesThePlate() {
        XCTAssertEqual(StickerFinish.milestone("First steps", hasPicture: true), .reverse)
        XCTAssertEqual(StickerFinish.milestone("First birthday", hasPicture: true), .cosmos)
    }

    func testCosmosIsThickAndTheRestAreVinyl() {
        XCTAssertEqual(StickerStock.stock(for: .cosmos), .thick)
        for finish in [StickerFinish.holo, .reverse, .glitter] {
            XCTAssertEqual(StickerStock.stock(for: finish), .vinyl)
        }
    }
}
