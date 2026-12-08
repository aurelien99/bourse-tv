import XCTest
@testable import Bourse

final class FormatTests: XCTestCase {
    private var suite = ""
    private var defaults: UserDefaults!

    override func setUp() {
        suite = "bourse-format-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
        FormatStore.defaults = defaults
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        FormatStore.defaults = .standard
    }

    func testExplicitNumberStylesGroupFourDigitsAndMatchTheSettingsPreview() {
        let sample = 1_234_567.89
        let index = 8150.11
        let cases: [(NumberStyle, String, String)] = [
            (.spaceComma, "1\u{00A0}234\u{00A0}567,89", "8\u{00A0}150,11"),
            (.commaPeriod, "1,234,567.89", "8,150.11"),
            (.periodComma, "1.234.567,89", "8.150,11"),
            (.spacePeriod, "1\u{00A0}234\u{00A0}567.89", "8\u{00A0}150.11"),
        ]
        for (style, preview, grouped) in cases {
            XCTAssertEqual(Numerals.preview(style, locale: Locale(identifier: "en_US")), preview, style.rawValue)
            XCTAssertEqual(formatted(index, style: style, locale: "en_US"), grouped, style.rawValue)
            XCTAssertFalse(grouped.contains("\u{202F}"), style.rawValue)
        }
    }

    func testAutomaticSeparatorsFollowTheDeviceLanguage() {
        let expected: [(String, String)] = [
            ("fr_FR", "8\u{00A0}150,11"),
            ("de_DE", "8.150,11"),
            ("de_CH", "8\u{2019}150.11"),
            ("fr_CH", "8\u{2019}150,11"),
            ("en_US", "8,150.11"),
            ("es_ES", "8.150,11"),
            ("it_IT", "8.150,11"),
            ("pt_PT", "8\u{00A0}150,11"),
            ("pt_BR", "8.150,11"),
            ("zh_Hans", "8,150.11"),
            ("ja_JP", "8,150.11"),
        ]
        for (identifier, grouped) in expected {
            XCTAssertEqual(
                formatted(8150.11, style: .automatic, locale: identifier),
                grouped,
                identifier
            )
            XCTAssertFalse(grouped.contains("\u{202F}"), identifier)
        }
    }

    func testPercentUsesTheDecimalMarkAndANarrowSpaceOnlyBeforeAComma() {
        XCTAssertEqual(percent(1.25, style: .spaceComma), "+1,25\u{00A0}%")
        XCTAssertEqual(percent(-0.4, style: .spaceComma), "-0,40\u{00A0}%")
        XCTAssertEqual(percent(0, style: .spaceComma), "0,00\u{00A0}%")
        XCTAssertEqual(percent(1.25, style: .commaPeriod), "+1.25%")
        XCTAssertEqual(percent(-0.4, style: .periodComma), "-0,40\u{00A0}%")
        XCTAssertEqual(percent(1.25, style: .spacePeriod), "+1.25%")
    }

    func testIndexSkipsTheCurrencyAndAMissingPriceUsesTheTranslatedWord() {
        FormatStore.number = .spaceComma
        let index = MarketFormat.price(8150.11, currency: "EUR", instrument: .index, decimals: 2)
        XCTAssertEqual(index, "8\u{00A0}150,11")
        let missing = MarketFormat.price(.nan, currency: "USD", instrument: .equity, decimals: 2)
        XCTAssertEqual(missing, L10n.text("Indisponible"))
        XCTAssertFalse(missing.contains("\u{2014}"))
        XCTAssertFalse(missing.contains("n.d."))
    }

    func testChoicesPersistAndDriveMarketFormat() {
        XCTAssertEqual(FormatStore.number, .automatic)
        XCTAssertEqual(FormatStore.date, .automatic)
        FormatStore.number = .commaPeriod
        FormatStore.date = .iso
        XCTAssertEqual(FormatStore.number, .commaPeriod)
        XCTAssertEqual(FormatStore.date, .iso)
        let reloaded = UserDefaults(suiteName: suite)
        FormatStore.defaults = reloaded!
        XCTAssertEqual(FormatStore.number, .commaPeriod)
        XCTAssertEqual(MarketFormat.price(8150.11, currency: "XXX", instrument: .index, decimals: 2), "8,150.11")
    }

    func testEveryDatePatternMatchesTheSettingsList() {
        let zone = TimeZone(identifier: "Europe/Paris")!
        let date = FormatStore.sampleDate
        let expected: [(DateStyle, String)] = [
            (.dayMonthYear, "19/08/2026"),
            (.dayMonthShort, "19/8/26"),
            (.monthDayShort, "8/19/26"),
            (.monthDayYear, "8/19/2026"),
            (.dotted, "19.08.2026"),
            (.dashed, "19-08-2026"),
            (.yearSlash, "2026/8/19"),
            (.yearDot, "2026.08.19"),
            (.iso, "2026-08-19"),
        ]
        for (style, text) in expected {
            XCTAssertEqual(DateText.date(date, style: style, timeZone: zone), text, style.rawValue)
            XCTAssertEqual(DateText.time(date, style: style, timeZone: zone), "15:30", style.rawValue)
        }
        let automatic = DateText.date(date, style: .automatic, timeZone: zone)
        XCTAssertFalse(automatic.isEmpty)
        XCTAssertNotEqual(automatic, "19/08/2026")
    }

    func testChartAxisAndClockFollowTheSavedDateStyle() {
        FormatStore.date = .dayMonthYear
        let time = FormatStore.sampleDate.timeIntervalSince1970
        XCTAssertEqual(MarketFormat.axis(time, mode: .day), "19/08/2026")
        XCTAssertEqual(MarketFormat.axis(time, mode: .intraday), "15:30")
        XCTAssertEqual(MarketFormat.scrub(time, mode: .month), "19/08/2026")
        let clock = MarketFormat.clock(FormatStore.sampleDate)
        XCTAssertEqual(clock.time, "15:30")
        XCTAssertEqual(clock.day, "19/08/2026")
        FormatStore.date = .iso
        XCTAssertEqual(MarketFormat.axis(time, mode: .year), "2026-08-19")
    }

    func testClockDayKeepsTheFormatterCase() {
        let tuesday = Date(timeIntervalSince1970: 1_796_126_400)
        XCTAssertEqual(MarketFormat.clock(tuesday, locale: Locale(identifier: "fr_FR")).day, "mar. 1 déc.")

        let spanish = MarketFormat.clock(tuesday, locale: Locale(identifier: "es_ES")).day
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.timeZone = TimeZone(identifier: "Europe/Paris")
        formatter.setLocalizedDateFormatFromTemplate("EEE d MMM")
        XCTAssertEqual(spanish, formatter.string(from: tuesday))
        XCTAssertTrue(spanish.contains("dic"), spanish)
        XCTAssertFalse(spanish.contains("Dic"), spanish)
    }

    private func formatted(_ value: Double, style: NumberStyle, locale: String) -> String {
        Numerals.number(
            value,
            minimumFractionDigits: 2,
            maximumFractionDigits: 2,
            style: style,
            locale: Locale(identifier: locale)
        )
    }

    private func percent(_ value: Double, style: NumberStyle) -> String {
        Numerals.percent(value, style: style, locale: Locale(identifier: "fr_FR"))
    }
}
