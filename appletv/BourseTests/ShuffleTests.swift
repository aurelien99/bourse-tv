import XCTest
@testable import Bourse

final class ShuffleTests: XCTestCase {
    func testNoAutomaticLaunchRemains() throws {
        let app = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Bourse")
        let files = try FileManager.default.contentsOfDirectory(at: app, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "swift" }
        XCTAssertFalse(files.isEmpty)
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            XCTAssertFalse(text.contains("Autoplay"), file.lastPathComponent)
            XCTAssertFalse(text.contains("idleSeconds"), file.lastPathComponent)
        }
    }

    func testShuffleWithFavoritesPlaysTheEightShowsThenConstellationThenMatch() {
        var played: [ConcreteMode] = []
        var mode = ConcreteMode.allCases[0]
        while true {
            played.append(mode)
            if mode.endsCycle { break }
            mode = mode.next
        }
        XCTAssertEqual(played, ConcreteMode.allCases)
        XCTAssertEqual(played.count, 8)
        XCTAssertNil(SleepMode.shuffle.concrete)
        XCTAssertNil(SleepMode.constellation.concrete)
        XCTAssertNil(SleepMode.match.concrete)

        let stages = ShuffleRotation.stages(favorites: ["AAPL"])
        XCTAssertEqual(stages, [.shows, .constellation, .match])
        XCTAssertEqual(ShuffleRotation.next(after: .shows, in: stages), .constellation)
        XCTAssertEqual(ShuffleRotation.next(after: .constellation, in: stages), .match)
        XCTAssertEqual(ShuffleRotation.next(after: .match, in: stages), .shows)
        XCTAssertEqual(ShuffleRotation.showDuration, .seconds(16))
    }

    func testShuffleWithoutFavoritesAlternatesAndMatchWithoutDuelSkipsItsTurn() {
        let stages = ShuffleRotation.stages(favorites: [])
        XCTAssertEqual(stages, [.constellation, .match])
        XCTAssertEqual(MatchDuels.duels(favorites: []), [MatchDuels.indices], "sans favori, Le Match joue CAC 40 contre S&P 500")
        XCTAssertEqual(ShuffleRotation.next(after: .constellation, in: stages), .match)
        XCTAssertEqual(ShuffleRotation.next(after: .match, in: stages), .constellation)
        XCTAssertEqual(ShuffleRotation.next(after: .shows, in: stages), .constellation, "une étape absente repart au début")

        XCTAssertEqual(ShuffleRotation.stages(hasFavorites: true, hasDuel: false), [.shows, .constellation])
        XCTAssertEqual(ShuffleRotation.stages(hasFavorites: false, hasDuel: false), [.constellation])
        XCTAssertEqual(ShuffleRotation.next(after: .constellation, in: [.constellation]), .constellation)
        XCTAssertNil(ShuffleRotation.next(after: .match, in: []))
    }

    func testGalleryListsElevenShowsInTheDecidedOrder() {
        XCTAssertEqual(GalleryEntry.order, [
            .constellation, .match,
            .horizon, .projector, .slideshow, .mosaic, .ribbon, .candles, .orbit, .balance,
            .shuffle,
        ])
        XCTAssertEqual(GalleryEntry.order.count, 11)
        XCTAssertEqual(Set(GalleryEntry.order), Set(SleepMode.allCases), "chaque spectacle a sa tuile, une seule fois")
        XCTAssertEqual(SleepMode.constellation.title, "La Constellation")
        XCTAssertEqual(SleepMode.match.title, "Le Match")
        for mode in GalleryEntry.order {
            XCTAssertFalse(mode.blurb.isEmpty, mode.rawValue)
        }
    }

    func testOnlySimplifiedChineseRisesInRed() {
        XCTAssertTrue(ColorConvention.risesInRed(language: "zh-Hans"))
        XCTAssertTrue(ColorConvention.risesInRed(language: "zh-Hans-CN"))
        for language in ["fr", "en", "es", "de", "it", "pt", "ja", "zh-Hant", "zh"] {
            XCTAssertFalse(ColorConvention.risesInRed(language: language), language)
        }
        XCTAssertFalse(ColorConvention.risesInRed(language: nil))
    }
}
