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

    func testEachKindOfMomentHasItsOwnSticker() {
        let shapes = ["First birthday": "rosette", "The day Ollie was born": "egg", "First smile": "heart",
                      "First laugh": "heart", "First tooth": "tooth", "First steps": "bootie", "First word": "bubble",
                      "First swim": "drop", "Slept through": "cloud", "Rolled over": "arch", "Sat up": "arch",
                      "Crawled": "arch", "First food": "apple", "First haircut": "ticket", "Waved at Nan": "quatrefoil"]
        for (title, shape) in shapes { XCTAssertEqual(StickerStyle.milestone(title).shape, "shape-" + shape, title) }
    }

    func testPartOfAWordIsNotAMatch() {
        for title in ["First babysitter", "New stroller", "A visit to Nan", "Newborn photos", "Met the stepdad", "Seafood pie"] {
            XCTAssertEqual(MomentKind(title), .other, title)
            XCTAssertEqual(StickerFinish.milestone(title), .holo, title)
        }
    }

    func testEveryStickerHasItsPictures() {
        let titles = ["First birthday", "Born", "First smile", "First tooth", "First steps", "First word", "First bath",
                      "Slept through", "Rolled over", "First food", "First haircut", "Waved"]
        for style in titles.map(StickerStyle.milestone) + [.pottyDay, .newFood, .card(0)] {
            XCTAssertNotNil(UIImage(named: style.shape), style.shape)
            XCTAssertNotNil(UIImage(named: StickerStyle.edge(of: style.shape)), style.shape)
            let emblem = style.emblem ?? ""
            for name in emblem.hasPrefix("icon-") ? [emblem + "-fill", emblem + "-line"] : [emblem] {
                XCTAssertNotNil(UIImage(named: name), name)
            }
        }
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
