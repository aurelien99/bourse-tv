import XCTest
@testable import Bourse

final class QuoteHonestyTests: XCTestCase {
    func testMergeKeepsLastRealPriceAndSkipsTheUnknownSymbol() {
        let earlier = Date(timeIntervalSince1970: 1_700_000_000)
        let later = Date(timeIntervalSince1970: 1_700_000_300)
        let kept = QuoteFixture.make(symbol: "MC.PA", price: 381.95, at: earlier)
        let fresh = QuoteFixture.make(symbol: "AIR.PA", price: 190.5, at: later)
        let merged = QuoteBoard.merge(
            symbols: ["MC.PA", "AIR.PA", "ZZZZ"],
            previous: ["MC.PA": kept],
            refresh: QuoteRefresh(quotes: [fresh], missing: ["MC.PA", "ZZZZ"], skipped: false)
        )

        XCTAssertEqual(merged["MC.PA"]?.price, 381.95)
        XCTAssertEqual(merged["MC.PA"]?.receivedAt, earlier)
        XCTAssertEqual(merged["AIR.PA"]?.price, 190.5)
        XCTAssertNil(merged["ZZZZ"])
        let allowed: Set<Double> = [381.95, 190.5]
        for quote in merged.values {
            XCTAssertTrue(allowed.contains(quote.price))
        }
    }

    func testSkippedRefreshDoesNotInventOrRestoreRemovedSymbols() {
        let kept = QuoteFixture.make(symbol: "MC.PA", price: 10, at: Date(timeIntervalSince1970: 20))
        let other = QuoteFixture.make(symbol: "AAPL", price: 20, at: Date(timeIntervalSince1970: 20))
        let merged = QuoteBoard.merge(
            symbols: ["MC.PA"],
            previous: ["MC.PA": kept, "AAPL": other],
            refresh: QuoteRefresh(quotes: [], missing: [], skipped: true)
        )
        XCTAssertEqual(merged.keys.sorted(), ["MC.PA"])
        XCTAssertEqual(merged["MC.PA"]?.price, 10)
    }

    func testSkippedRefreshSurfacesTheCachedRealQuote() {
        let cached = QuoteFixture.make(symbol: "MC.PA", price: 12, at: Date(timeIntervalSince1970: 30))
        let merged = QuoteBoard.merge(
            symbols: ["MC.PA", "ZZZZ"],
            previous: [:],
            refresh: QuoteRefresh(quotes: [cached], missing: ["ZZZZ"], skipped: true)
        )
        XCTAssertEqual(merged["MC.PA"]?.price, 12)
        XCTAssertNil(merged["ZZZZ"])
    }

    func testParserDropsAQuoteWithNoRealPrice() {
        let payload: [String: Any] = [
            "spark": [
                "result": [
                    [
                        "response": [
                            [
                                "meta": ["symbol": "ZZZZ"],
                                "timestamp": [NSNumber(value: 10)],
                                "indicators": ["quote": [["close": [NSNull()]]]],
                            ],
                        ],
                    ],
                ],
            ],
        ]
        let quotes = MarketClient.parseSpark(payload, receivedAt: Date(timeIntervalSince1970: 10))
        XCTAssertTrue(quotes.isEmpty)
    }

    func testParserUsesThePriceYahooSent() {
        let received = Date(timeIntervalSince1970: 1_700_000_000)
        let payload: [String: Any] = [
            "spark": [
                "result": [
                    [
                        "response": [
                            [
                                "meta": [
                                    "symbol": "MC.PA",
                                    "shortName": "LVMH",
                                    "currency": "EUR",
                                    "instrumentType": "EQUITY",
                                    "regularMarketPrice": NSNumber(value: 400.5),
                                    "previousClose": NSNumber(value: 390),
                                    "fullExchangeName": "Paris",
                                ],
                                "timestamp": [NSNumber(value: 1_700_000_000)],
                                "indicators": ["quote": [["close": [NSNumber(value: 400.5)]]]],
                            ],
                        ],
                    ],
                ],
            ],
        ]
        let quotes = MarketClient.parseSpark(payload, receivedAt: received)
        XCTAssertEqual(quotes.count, 1)
        XCTAssertEqual(quotes[0].symbol, "MC.PA")
        XCTAssertEqual(quotes[0].price, 400.5)
        XCTAssertEqual(quotes[0].previousClose, 390)
        XCTAssertEqual(quotes[0].receivedAt, received)
    }

    func testRefreshWaitsFiveMinutesWhenEveryKnownMarketIsClosed() {
        let saturday = paris(year: 2026, month: 11, day: 28, hour: 12, minute: 0)
        XCTAssertEqual(Sessions.refreshInterval(symbols: ["MC.PA", "AAPL"], now: saturday), .seconds(300))
        XCTAssertEqual(Sessions.minimumAge(symbol: "^FCHI", now: saturday), 300)

        let evening = paris(year: 2026, month: 11, day: 25, hour: 23, minute: 0)
        XCTAssertEqual(Sessions.refreshInterval(symbols: ["MC.PA", "AAPL"], now: evening), .seconds(300))
    }

    func testRefreshStaysAtThirtySecondsWhenAMarketIsOpen() {
        let parisMorning = paris(year: 2026, month: 11, day: 25, hour: 10, minute: 0)
        XCTAssertEqual(Sessions.hours(symbol: "MC.PA", now: parisMorning), .open)
        XCTAssertEqual(Sessions.refreshInterval(symbols: ["MC.PA"], now: parisMorning), .seconds(30))

        let parisEveningNewYorkOpen = paris(year: 2026, month: 11, day: 25, hour: 18, minute: 0)
        XCTAssertEqual(Sessions.hours(symbol: "MC.PA", now: parisEveningNewYorkOpen), .closed)
        XCTAssertEqual(Sessions.hours(symbol: "AAPL", now: parisEveningNewYorkOpen), .open)
        XCTAssertEqual(Sessions.refreshInterval(symbols: ["MC.PA", "AAPL"], now: parisEveningNewYorkOpen), .seconds(30))
    }

    func testUnknownVenueIsNotTreatedAsClosed() {
        let saturday = paris(year: 2026, month: 11, day: 28, hour: 12, minute: 0)
        XCTAssertEqual(Sessions.hours(symbol: "VOD.L", now: saturday), .unknown)
        XCTAssertEqual(Sessions.refreshInterval(symbols: ["VOD.L"], now: saturday), .seconds(30))
    }

    private func paris(year: Int, month: Int, day: Int, hour: Int, minute: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }
}

enum QuoteFixture {
    static func make(symbol: String, price: Double, at: Date) -> Quote {
        Quote(
            symbol: symbol,
            name: symbol,
            exchange: "Paris",
            currency: "EUR",
            instrument: .equity,
            price: price,
            previousClose: price,
            change: 0,
            changePercent: 0,
            dayHigh: price,
            dayLow: price,
            volume: nil,
            fiftyTwoWeekHigh: nil,
            fiftyTwoWeekLow: nil,
            decimals: 2,
            sparkline: [price],
            sparkTimes: [at.timeIntervalSince1970],
            receivedAt: at
        )
    }
}
