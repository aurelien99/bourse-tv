import XCTest
@testable import Bourse

private func balanceQuote(_ name: String, _ percent: Double) -> Quote {
    let price = 100 * (1 + percent / 100)
    return Quote(
        symbol: name, name: name, exchange: "Paris", currency: "EUR", instrument: .equity,
        price: price, previousClose: 100, change: price - 100, changePercent: percent,
        dayHigh: nil, dayLow: nil, volume: nil, fiftyTwoWeekHigh: nil, fiftyTwoWeekLow: nil,
        decimals: 2, sparkline: [100, price], sparkTimes: [0, 1], receivedAt: Date(timeIntervalSince1970: 0)
    )
}

final class BalanceScaleTests: XCTestCase {
    func testLargestMoveReachesTheEdge() {
        let span = BalanceScale.span([4, -8, 1])
        XCTAssertEqual(span, 8)
        XCTAssertEqual(BalanceScale.fraction(percent: -8, span: span), -1)
        XCTAssertEqual(BalanceScale.fraction(percent: 4, span: span), 0.5)
    }

    func testQuietSessionStaysNearTheAxis() {
        let span = BalanceScale.span([0.2, -0.1])
        XCTAssertEqual(span, 1)
        XCTAssertEqual(BalanceScale.fraction(percent: 0.2, span: span), 0.2, accuracy: 0.000_001)
        XCTAssertEqual(BalanceScale.fraction(percent: 0, span: span), 0)
    }

    func testPlanUsesTwoColumnsWhenOneColumnWouldPassUnder23() {
        let wide = BalanceScale.plan(count: 10, height: 800)
        XCTAssertEqual(wide.columns, 1)
        XCTAssertGreaterThanOrEqual(wide.font, 23)
        XCTAssertLessThanOrEqual(wide.font, 32)

        let crowded = BalanceScale.plan(count: 40, height: 800)
        XCTAssertEqual(crowded.columns, 2)
        XCTAssertGreaterThanOrEqual(crowded.font, 23)
    }

    func testDeclinesRunFromLightToDeepAndAdvancesFromStrongToWeak() {
        let quotes = [
            balanceQuote("Léger", -0.3),
            balanceQuote("Fort", -4.2),
            balanceQuote("Moyen", -1.1),
            balanceQuote("Haute", 3.4),
            balanceQuote("Faible", 0.2),
            balanceQuote("Plate", 0),
            balanceQuote("Autre", 1.5),
        ]
        XCTAssertEqual(BalanceScale.declines(quotes).map(\.name), ["Léger", "Moyen", "Fort"])
        XCTAssertEqual(BalanceScale.advances(quotes).map(\.name), ["Haute", "Autre", "Faible"])
        XCTAssertEqual(BalanceScale.flats(quotes).map(\.name), ["Plate"])
        let lanes = BalanceScale.columns(BalanceScale.declines(quotes), count: 2)
        XCTAssertEqual(lanes.map { $0.map(\.name) }, [["Léger", "Moyen"], ["Fort"]])
    }

    func testPercentSitsAgainstTheAxisAndMissingPriceStaysAPlaceholder() {
        XCTAssertEqual(
            BalanceRowOrder.fields(percentTowardAxis: false),
            [.name, .price, .percent]
        )
        XCTAssertEqual(
            BalanceRowOrder.fields(percentTowardAxis: true),
            [.percent, .price, .name]
        )
        var missing = balanceQuote("Sans cours", -1)
        missing.price = .nan
        XCTAssertEqual(BalanceRowOrder.priceText(missing), L10n.text("Indisponible"))
        XCTAssertFalse(BalanceRowOrder.priceText(missing).contains("\u{2014}"))
        let priced = balanceQuote("L’Oréal", -0.3)
        XCTAssertNotEqual(BalanceRowOrder.priceText(priced), L10n.text("Indisponible"))
    }

    func testRibbonOffsetStaysInsideOneMeasuredLoop() {
        let period = RibbonTrack.period(unitWidth: 2400, spacing: 48)
        XCTAssertEqual(period, 2448)
        XCTAssertEqual(RibbonTrack.copies(viewport: 1920, period: period), 2)
        let offset = RibbonTrack.offset(elapsed: 20, speed: 70, period: period)
        XCTAssertGreaterThanOrEqual(offset, 0)
        XCTAssertLessThan(offset, period)
        XCTAssertEqual(RibbonTrack.offset(elapsed: 0, speed: 70, period: 0), 0)
    }
}
