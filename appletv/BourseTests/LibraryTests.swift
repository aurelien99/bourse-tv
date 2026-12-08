import XCTest
@testable import Bourse

final class CatalogTests: XCTestCase {
    func testEveryKeyHasEightLanguages() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Bourse/Localizable.xcstrings")
        let data = try Data(contentsOf: url)
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let strings = try XCTUnwrap(root["strings"] as? [String: Any])
        let required = ["en", "fr", "es", "de", "it", "pt", "zh-Hans", "ja"]
        XCTAssertFalse(strings.isEmpty)
        for (key, raw) in strings {
            let entry = try XCTUnwrap(raw as? [String: Any], key)
            let locs = try XCTUnwrap(entry["localizations"] as? [String: Any], key)
            for language in required {
                let localization = try XCTUnwrap(locs[language] as? [String: Any], "\(key) \(language)")
                let unit = try XCTUnwrap(localization["stringUnit"] as? [String: Any], "\(key) \(language)")
                let value = try XCTUnwrap(unit["value"] as? String, "\(key) \(language)")
                XCTAssertFalse(value.isEmpty, "\(key) \(language)")
            }
        }
    }
}

@MainActor
final class LibraryTests: XCTestCase {
    private var suite = ""

    override func setUp() {
        suite = "bourse-tests-\(UUID().uuidString)"
    }

    override func tearDown() {
        UserDefaults().removePersistentDomain(forName: suite)
    }

    func testInstallationDefaultsApplyOnlyWhenNothingWasSaved() {
        XCTAssertEqual(Symbols.defaults, ["AAPL", "TSLA", "SPCX", "BTC-USD", "^GSPC", "^FCHI"])
        XCTAssertEqual(DisplayName.preferred["BTC-USD"], "Bitcoin")
        XCTAssertEqual(DisplayName.preferred["^GSPC"], "S&P 500")
        XCTAssertEqual(DisplayName.preferred["^FCHI"], "CAC 40")
        XCTAssertNil(DisplayName.preferred["SPCX"])

        let defaults = makeDefaults()
        XCTAssertEqual(Library(defaults: defaults).symbols, Symbols.defaults)

        defaults.set(["OR.PA"], forKey: "bourse-tv-favorites")
        XCTAssertEqual(Library(defaults: defaults).symbols, ["OR.PA"])

        defaults.set([String](), forKey: "bourse-tv-favorites")
        XCTAssertEqual(Library(defaults: defaults).symbols, [])
    }

    func testFirstLaunchOpensHomeAndKeepsTheChosenShow() {
        let defaults = makeDefaults()
        XCTAssertNil(Library(defaults: defaults).mode)
        XCTAssertEqual(Session().screen, .home)
        Library(defaults: defaults).select(.balance)
        XCTAssertEqual(Library(defaults: defaults).mode, .balance)
    }

    func testStoredTideFallsBackToHome() {
        let defaults = makeDefaults()
        defaults.set("tide", forKey: "bourse-tv-mode")
        XCTAssertNil(Library(defaults: defaults).mode)
        XCTAssertNil(defaults.string(forKey: "bourse-tv-mode"))
        XCTAssertEqual(Session().screen, .home)

        defaults.set("orbit", forKey: "bourse-tv-mode")
        XCTAssertEqual(Library(defaults: defaults).mode, .orbit)
        XCTAssertEqual(defaults.string(forKey: "bourse-tv-mode"), "orbit")
    }

    func testFirstLaunchSeedsDefaultsOnlyOnce() {
        let defaults = makeDefaults()
        let first = Library(defaults: defaults)
        XCTAssertEqual(first.symbols, Symbols.defaults)

        first.remove(Symbols.defaults[0])
        let second = Library(defaults: defaults)
        XCTAssertEqual(second.symbols.first, Symbols.defaults[1])
        XCTAssertFalse(second.symbols.contains(Symbols.defaults[0]))
    }

    func testEmptyListStaysEmpty() {
        let defaults = makeDefaults()
        defaults.set([String](), forKey: "bourse-tv-favorites")
        let library = Library(defaults: defaults)
        XCTAssertEqual(library.symbols, [])
        let again = Library(defaults: defaults)
        XCTAssertEqual(again.symbols, [])
    }

    func testRemovePersistsRemainingOrderAndClearsSelection() {
        let defaults = makeDefaults()
        defaults.set(["MC.PA", "TTE.PA", "AIR.PA", "AAPL"], forKey: "bourse-tv-favorites")
        let library = Library(defaults: defaults)
        var selected: String? = "TTE.PA"

        library.remove("TTE.PA")
        XCTAssertEqual(library.symbols, ["MC.PA", "AIR.PA", "AAPL"])
        if let current = selected, !library.symbols.contains(current) {
            selected = library.symbols.first
        }
        XCTAssertEqual(selected, "MC.PA")

        library.remove("ABSENT.PA")
        XCTAssertEqual(library.symbols, ["MC.PA", "AIR.PA", "AAPL"])

        selected = "AAPL"
        library.remove("AAPL")
        XCTAssertEqual(library.symbols, ["MC.PA", "AIR.PA"])
        if let current = selected, !library.symbols.contains(current) {
            selected = library.symbols.first
        }
        XCTAssertEqual(selected, "MC.PA")

        let reloaded = Library(defaults: defaults)
        XCTAssertEqual(reloaded.symbols, ["MC.PA", "AIR.PA"])
        XCTAssertFalse(reloaded.symbols.contains("TTE.PA"))

        reloaded.remove("MC.PA")
        reloaded.remove("AIR.PA")
        selected = reloaded.symbols.first
        XCTAssertNil(selected)
        XCTAssertEqual(Library(defaults: defaults).symbols, [])
    }

    func testMoveReordersAndPersists() {
        let defaults = makeDefaults()
        defaults.set(["MC.PA", "AIR.PA", "AAPL"], forKey: "bourse-tv-favorites")
        let library = Library(defaults: defaults)
        library.move("AAPL", by: -1)
        XCTAssertEqual(library.symbols, ["MC.PA", "AAPL", "AIR.PA"])
        library.move("MC.PA", by: -1)
        XCTAssertEqual(library.symbols, ["MC.PA", "AAPL", "AIR.PA"])

        let reloaded = Library(defaults: defaults)
        XCTAssertEqual(reloaded.symbols, ["MC.PA", "AAPL", "AIR.PA"])
    }

    private func makeDefaults() -> UserDefaults {
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }
}
