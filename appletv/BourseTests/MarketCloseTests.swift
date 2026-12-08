import XCTest
@testable import Bourse

final class MarketCloseTests: XCTestCase {
    func testTodayStaysOutUntilTheParisCloseIsSettled() {
        let points = series(.paris, [(3, 23, 100), (3, 24, 101), (3, 25, 99.5), (3, 26, 102), (3, 29, 103.5), (3, 30, 110)])

        let afternoon = MarketClose.sessions(points, market: .paris, now: date(.paris, 3, 30, 17, 39))
        XCTAssertEqual(afternoon.count, 4)
        XCTAssertEqual(dayMonth(afternoon[0].day, .paris), [29, 3])
        XCTAssertEqual(afternoon[0].changePercent, (103.5 - 102) / 102 * 100, accuracy: 1e-9)
        XCTAssertEqual(dayMonth(afternoon[3].day, .paris), [24, 3])

        let evening = MarketClose.sessions(points, market: .paris, now: date(.paris, 3, 30, 17, 40))
        XCTAssertEqual(dayMonth(evening[0].day, .paris), [30, 3])
        XCTAssertEqual(evening[0].changePercent, (110 - 103.5) / 103.5 * 100, accuracy: 1e-9)
    }

    func testWeekendShowsTheFridayClose() {
        let points = series(.paris, [(3, 24, 101), (3, 25, 99.5), (3, 26, 102)])
        let saturday = MarketClose.sessions(points, market: .paris, now: date(.paris, 3, 27, 11, 0))
        XCTAssertEqual(dayMonth(saturday[0].day, .paris), [26, 3])
    }

    func testNewYorkCloseFollowsNewYorkTime() {
        let points = series(.newYork, [(3, 24, 50), (3, 25, 51), (3, 26, 50.5)])
        let before = MarketClose.sessions(points, market: .newYork, now: date(.newYork, 3, 26, 16, 9))
        XCTAssertEqual(dayMonth(before[0].day, .newYork), [25, 3])
        let after = MarketClose.sessions(points, market: .newYork, now: date(.newYork, 3, 26, 16, 10))
        XCTAssertEqual(dayMonth(after[0].day, .newYork), [26, 3])
    }

    func testParserKeepsOnlyRealCloses() throws {
        let payload: [String: Any] = [
            "chart": [
                "result": [
                    [
                        "meta": ["symbol": "^FCHI"],
                        "timestamp": [NSNumber(value: 10), NSNumber(value: 20), NSNumber(value: 30)],
                        "indicators": ["quote": [["close": [NSNumber(value: 7_000.5), NSNull(), NSNumber(value: 7_010)]]]],
                    ],
                ],
            ],
        ]
        let received = Date(timeIntervalSince1970: 99)
        let closes = try XCTUnwrap(MarketClose.parseDaily(payload, symbol: "^FCHI", receivedAt: received))
        XCTAssertEqual(closes.points, [QuotePoint(time: 10, close: 7_000.5), QuotePoint(time: 30, close: 7_010)])
        XCTAssertEqual(closes.receivedAt, received)
        let empty: [String: Any] = ["chart": ["result": [Any]()]]
        XCTAssertNil(MarketClose.parseDaily(empty, symbol: "^FCHI", receivedAt: received))
    }

    func testLateAfterThreeMissedIntervals() {
        let received = Date(timeIntervalSince1970: 1_000)
        XCTAssertEqual(DataFreshness.make(receivedAt: received, now: received.addingTimeInterval(89), interval: .seconds(30)), .current)
        XCTAssertEqual(DataFreshness.make(receivedAt: received, now: received.addingTimeInterval(90), interval: .seconds(30)), .late(since: received))
        XCTAssertEqual(DataFreshness.make(receivedAt: received, now: received.addingTimeInterval(899), interval: .seconds(300)), .current)
        XCTAssertNil(DataFreshness.lateText(.current, now: received))
        XCTAssertNotNil(DataFreshness.lateText(.late(since: received), now: received.addingTimeInterval(900)))
    }

    func testToneFollowsTheDisplayedRoundingAndChineseRed() {
        XCTAssertEqual(ChangeTone(0.004), .flat)
        XCTAssertEqual(ChangeTone(-0.006), .fall)
        XCTAssertEqual(ChangeTone(1.2), .rise)
        XCTAssertEqual(ChangeTone(.nan), .flat)
        XCTAssertTrue(ColorConvention.risesInRed(language: "zh-Hans"))
        XCTAssertFalse(ColorConvention.risesInRed(language: "ja"))
        XCTAssertFalse(ColorConvention.risesInRed(language: nil))
    }

    // MARK: - Fixtures

    private func series(_ market: CloseMarket, _ days: [(Int, Int, Double)]) -> [QuotePoint] {
        let opening = market == .paris ? Sessions.parisHours.open : Sessions.newYorkHours.open
        return days.map { month, day, close in
            QuotePoint(time: date(market, month, day, opening / 60, opening % 60).timeIntervalSince1970, close: close)
        }
    }

    private func date(_ market: CloseMarket, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = market.timeZone
        return calendar.date(from: DateComponents(year: 2027, month: month, day: day, hour: hour, minute: minute))!
    }

    private func dayMonth(_ date: Date, _ market: CloseMarket) -> [Int] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = market.timeZone
        let parts = calendar.dateComponents([.day, .month], from: date)
        return [parts.day ?? 0, parts.month ?? 0]
    }
}
