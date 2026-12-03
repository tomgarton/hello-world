import XCTest
@testable import Puggle

/// Special days: the right dates, only where they're marked.
final class SpecialDayTests: XCTestCase {
    private let calendar = Calendar(identifier: .gregorian)

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    func testEasterSunday() {
        for (year, month, day) in [(2025, 4, 20), (2026, 4, 5), (2027, 3, 28), (2028, 4, 16), (2038, 4, 25)] {
            XCTAssertEqual(SpecialDay.easterSunday(year, calendar: calendar), date(year, month, day, 0), "\(year)")
        }
    }

    func testEasterRunsFromGoodFridayToEasterMonday() {
        XCTAssertNil(SpecialDay.on(date(2026, 4, 2), region: "GB", calendar: calendar))
        for day in 3...6 { XCTAssertEqual(SpecialDay.on(date(2026, 4, day), region: "GB", calendar: calendar), .easter) }
        XCTAssertNil(SpecialDay.on(date(2026, 4, 7), region: "GB", calendar: calendar))
    }

    func testOnlyWhereTheDayIsMarked() {
        XCTAssertEqual(SpecialDay.on(date(2026, 11, 5), region: "GB", calendar: calendar), .bonfireNight)
        XCTAssertEqual(SpecialDay.on(date(2026, 11, 5), region: "NZ", calendar: calendar), .bonfireNight)
        XCTAssertNil(SpecialDay.on(date(2026, 11, 5), region: "US", calendar: calendar))
        XCTAssertEqual(SpecialDay.on(date(2026, 10, 31), region: "AU", calendar: calendar), .halloween)
        XCTAssertNil(SpecialDay.on(date(2026, 10, 31), region: "JP", calendar: calendar))
        // Orthodox Easter falls on another weekend, so the Western one isn't shown there.
        XCTAssertNil(SpecialDay.on(date(2026, 4, 5), region: "GR", calendar: calendar))
        XCTAssertEqual(SpecialDay.on(date(2026, 12, 25), region: "GR", calendar: calendar), .christmas)
    }

    func testNewYearsEveIsEverywhereAndRunsPastMidnight() {
        XCTAssertEqual(SpecialDay.on(date(2026, 12, 31, 23), region: "JP", calendar: calendar), .newYearsEve)
        XCTAssertEqual(SpecialDay.on(date(2027, 1, 1, 0), region: nil, calendar: calendar), .newYearsEve)
        XCTAssertNil(SpecialDay.on(date(2027, 1, 1, 9), region: "GB", calendar: calendar))
    }

    func testChristmasIsTheTwentyFourthToTheTwentySixth() {
        XCTAssertNil(SpecialDay.on(date(2026, 12, 23), region: "AU", calendar: calendar))
        XCTAssertEqual(SpecialDay.on(date(2026, 12, 24), region: "AU", calendar: calendar), .christmas)
        XCTAssertEqual(SpecialDay.on(date(2026, 12, 26), region: "AU", calendar: calendar), .christmas)
    }
}

/// Month birthdays: the pages the scrapbook adds by itself.
final class MonthBirthdayTests: XCTestCase {
    private let calendar = Calendar(identifier: .gregorian)

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    func testEveryMonthSinceTheChildWasAdded() {
        // Born 24 June, added the same day, looked at on 3 December: one to five months.
        let found = MonthBirthday.all(born: date(2026, 6, 24), since: date(2026, 6, 24), now: date(2026, 12, 3), calendar: calendar)
        XCTAssertEqual(found.map(\.months), [1, 2, 3, 4, 5])
        XCTAssertEqual(calendar.component(.day, from: found[4].date), 24)
        XCTAssertEqual(calendar.component(.month, from: found[4].date), 11)
    }

    func testAChildAddedLateArrivesWithOnlyTheLatest() {
        // Born April 2024, added today at two and a half: only "two years old".
        let found = MonthBirthday.all(born: date(2024, 4, 29), since: date(2026, 12, 3), now: date(2026, 12, 3), calendar: calendar)
        XCTAssertEqual(found.map(\.months), [24])
        XCTAssertEqual(found[0].title, "Two years old")
    }

    func testNothingBeforeTheFirstMonth() {
        XCTAssertTrue(MonthBirthday.all(born: date(2026, 11, 20), since: date(2026, 11, 20), now: date(2026, 12, 3), calendar: calendar).isEmpty)
    }

    func testAfterTheFirstYearItIsYearly() {
        let found = MonthBirthday.all(born: date(2025, 1, 10), since: date(2025, 1, 10), now: date(2026, 12, 3), calendar: calendar)
        XCTAssertEqual(found.map(\.months), Array(1...12))
        XCTAssertEqual(MonthBirthday(months: 1, date: date(2025, 2, 10)).title, "One month old")
        XCTAssertEqual(MonthBirthday(months: 12, date: date(2026, 1, 10)).title, "One year old")
    }
}
