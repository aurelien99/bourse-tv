import XCTest
@testable import Bourse

enum CatalogFixture {
    static let languages = ["fr", "en", "es", "de", "it", "pt", "zh-Hans", "ja"]
    static let adviceWords = ["acheter", "vendre", "conseil", "recommandation", "objectif de cours", "buy", "sell", "advice", "recommend", "price target"]

    /// Valeurs du catalogue par clé puis par langue.
    static func values() throws -> [String: [String: String]] {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Bourse/Localizable.xcstrings")
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let strings = try XCTUnwrap(root["strings"] as? [String: [String: Any]])
        var result: [String: [String: String]] = [:]
        for (key, entry) in strings {
            let locs = entry["localizations"] as? [String: [String: Any]] ?? [:]
            for (language, loc) in locs {
                if let value = (loc["stringUnit"] as? [String: Any])?["value"] as? String {
                    result[key, default: [:]][language] = value
                }
            }
        }
        return result
    }

    static func assertTranslated(_ keys: [String], file: StaticString = #filePath, line: UInt = #line) throws {
        let catalog = try values()
        for key in keys {
            let bare = key.replacingOccurrences(of: #"%\d+\$@"#, with: "", options: .regularExpression)
            XCTAssertNil(bare.rangeOfCharacter(from: .decimalDigits), "chiffre dans la clé \(key)", file: file, line: line)
            let entry = try XCTUnwrap(catalog[key], "clé absente : \(key)", file: file, line: line)
            for language in languages {
                let value = try XCTUnwrap(entry[language], "\(key) \(language)", file: file, line: line)
                XCTAssertFalse(value.isEmpty, "\(key) \(language)", file: file, line: line)
                for word in adviceWords {
                    XCTAssertFalse(value.lowercased().contains(word), "\(key) \(language) : \(word)", file: file, line: line)
                }
            }
        }
    }
}

final class ConstellationTests: XCTestCase {
    private var suite = ""

    override func setUp() {
        suite = "bourse-constellation-\(UUID().uuidString)"
        FormatStore.defaults = UserDefaults(suiteName: suite) ?? .standard
    }

    override func tearDown() {
        UserDefaults().removePersistentDomain(forName: suite)
        FormatStore.defaults = .standard
    }

    func testRadiusFollowsCapitalisationWithSevenPointFloor() {
        XCTAssertEqual(ConstellationLayout.radius(cap: nil, total: 100), 7)
        XCTAssertEqual(ConstellationLayout.radius(cap: 0, total: 100), 7)
        XCTAssertEqual(ConstellationLayout.radius(cap: 11, total: 100), 29, accuracy: 0.01)
        XCTAssertEqual(ConstellationLayout.radius(cap: 4, total: 100), 18.36, accuracy: 0.01)
        XCTAssertEqual(ConstellationLayout.radius(cap: 0.6, total: 100), 9.6, accuracy: 0.01)
        let stars = sampleSnapshot().stars
        let radii = ConstellationLayout.radii(stars)
        XCTAssertGreaterThan(radii["MC.PA"] ?? 0, radii["AIR.PA"] ?? 0)
        XCTAssertGreaterThan(radii["AIR.PA"] ?? 0, radii["AC.PA"] ?? 0)
        XCTAssertTrue(radii.values.allSatisfy { $0 >= 7 })
    }

    func testPlacementIsDeterministicAndIgnoresTheChosenSectorAndTheChange() {
        let stars = sampleSnapshot().stars
        let first = ConstellationLayout.place(stars, factor: 1)
        let second = ConstellationLayout.place(stars, factor: 1)
        XCTAssertEqual(first.stars, second.stars)
        XCTAssertEqual(first.cells, second.cells)
        var moved = stars
        for index in moved.indices { moved[index].changePercent = -(moved[index].changePercent ?? 0) }
        XCTAssertEqual(ConstellationLayout.place(moved, factor: 1).stars, first.stars)
        XCTAssertEqual(first.stars.count, 40)
    }

    func testNoStarLeavesTheSafeArea() {
        let stars = sampleSnapshot().stars
        let safe = ConstellationLayout.safe
        for factor in [0.82, 1, 1.35] {
            let placed = ConstellationLayout.place(stars, factor: factor)
            XCTAssertEqual(placed.stars.count, 40)
            for star in placed.stars {
                XCTAssertGreaterThanOrEqual(star.x - star.radius, safe.x, star.symbol)
                XCTAssertLessThanOrEqual(star.x + star.radius, safe.maxX, star.symbol)
                XCTAssertGreaterThanOrEqual(star.y - star.radius, ConstellationLayout.sky(factor: factor).y, star.symbol)
                XCTAssertLessThanOrEqual(star.y + star.radius, ConstellationLayout.sky(factor: factor).maxY, star.symbol)
            }
            for cell in placed.cells {
                XCTAssertTrue(safe.contains(cell.title.box), cell.sector.rawValue)
            }
        }
    }

    func testLabelsOfTwentyThreePointsNeverOverlap() {
        let stars = sampleSnapshot().stars
        for factor in [0.82, 1, 1.35] {
            let placed = ConstellationLayout.place(stars, factor: factor)
            for filter in ConstellationModel.filters(stars) {
                let labels = ConstellationLayout.labels(stars: stars, placed: placed.stars, cells: placed.cells, filter: filter, factor: factor)
                let boxes = labels.map(\.box) + placed.cells.map(\.title.box)
                for (i, a) in boxes.enumerated() {
                    XCTAssertTrue(ConstellationLayout.safe.contains(a))
                    for b in boxes[(i + 1)...] {
                        XCTAssertFalse(a.intersects(b), "\(factor) \(String(describing: filter))")
                    }
                }
                for label in labels {
                    XCTAssertGreaterThanOrEqual(label.size, 23)
                    XCTAssertFalse(placed.stars.contains { label.box.intersectsCircle(x: $0.x, y: $0.y, r: $0.radius) }, label.text)
                }
                XCTAssertTrue(placed.cells.allSatisfy { $0.title.size >= 23 })
            }
        }
    }

    func testCrowdedLabelsAreDroppedButEveryStarKeepsItsShape() {
        let crowd = (0..<40).map { index in
            Star(symbol: "X\(index).PA", name: "Unibail-Rodamco-Westfield \(index)", sector: .others, marketCap: Double(40 - index), close: 10, changePercent: 1)
        }
        let placed = ConstellationLayout.place(crowd, factor: 1.35)
        XCTAssertEqual(placed.stars.count, 40)
        let labels = ConstellationLayout.labels(stars: crowd, placed: placed.stars, cells: placed.cells, filter: .others, factor: 1.35)
        XCTAssertLessThan(labels.count, 40)
        for star in placed.stars {
            XCTAssertTrue(ConstellationLayout.safe.contains(Box(x: star.x - star.radius, y: star.y - star.radius, width: 2 * star.radius, height: 2 * star.radius)))
        }
    }

    func testTodayStaysOutUntilSettledAndEveryStarSharesTheSameDate() {
        let members = [PresetEntry(symbol: "MC.PA", name: "LVMH"), PresetEntry(symbol: "OR.PA", name: "L’Oréal"), PresetEntry(symbol: "AI.PA", name: "Air Liquide")]
        let mc = closes("MC.PA", [(11, 30, 100), (12, 1, 102), (12, 2, 90)])
        let or = closes("OR.PA", [(11, 30, 50), (12, 1, 49), (12, 2, 60)])
        let ai = closes("AI.PA", [(11, 27, 20), (11, 30, 21)])
        let afternoon = ConstellationModel.snapshot(members: members, closes: [mc, or, ai], caps: [:], now: paris(12, 2, 17, 39))
        XCTAssertEqual(dayMonth(try XCTUnwrap(afternoon.day)), [1, 12])
        XCTAssertEqual(afternoon.stars[0].changePercent ?? 0, 2, accuracy: 1e-9)
        XCTAssertEqual(afternoon.stars[1].changePercent ?? 0, -2, accuracy: 1e-9)
        XCTAssertNil(afternoon.stars[2].changePercent, "une séance plus ancienne n’est pas mêlée aux autres")
        XCTAssertEqual(afternoon.stars[2].shape, .missing)

        let evening = ConstellationModel.snapshot(members: members, closes: [mc, or, ai], caps: [:], now: paris(12, 2, 17, 40))
        XCTAssertEqual(dayMonth(try XCTUnwrap(evening.day)), [2, 12])
        XCTAssertEqual(evening.stars[0].changePercent ?? 0, (90 - 102) / 102 * 100, accuracy: 1e-9)
    }

    func testCensusUsesTheDisplayedRounding() {
        let stars = [0.004, -0.004, 0.006, -0.006, nil].enumerated().map { index, change in
            Star(symbol: "S\(index)", name: "S", sector: .others, marketCap: nil, close: nil, changePercent: change)
        }
        XCTAssertEqual(ConstellationModel.census(stars), StarCensus(rise: 1, fall: 1, flat: 2, missing: 1))
        XCTAssertEqual(ConstellationModel.censusParts(ConstellationModel.census(stars)).count, 4)
        XCTAssertEqual(ConstellationModel.censusParts(StarCensus(rise: 3, fall: 1, flat: 0, missing: 0)).count, 3)
    }

    func testShapeAndToneFollowTheRoundingAndChineseRed() {
        XCTAssertEqual(StarShape(change: 1.2), .disc)
        XCTAssertEqual(StarShape(change: -0.5), .ring)
        XCTAssertEqual(StarShape(change: 0.004), .dot)
        XCTAssertEqual(StarShape(change: -0.004), .dot)
        XCTAssertEqual(StarShape(change: nil), .missing)
        XCTAssertTrue(ColorConvention.risesInRed(language: "zh-Hans"))
        XCTAssertFalse(ColorConvention.risesInRed(language: "fr"))
    }

    func testMissingCapitalisationKeepsTheFloorAndSaysSo() throws {
        let snapshot = sampleSnapshot()
        let star = try XCTUnwrap(snapshot.stars.first { $0.symbol == "BVI.PA" })
        XCTAssertNil(star.marketCap)
        XCTAssertEqual(ConstellationLayout.radii(snapshot.stars)["BVI.PA"], 7)
        XCTAssertEqual(ConstellationModel.capText(star), L10n.text("Capitalisation indisponible"))
        XCTAssertTrue(ConstellationModel.spoken(star, day: snapshot.day).contains(L10n.text("Capitalisation indisponible")))
    }

    func testMissingChangeIsAGreyDotWithoutValue() {
        let star = Star(symbol: "AC.PA", name: "Accor", sector: .consumerServices, marketCap: 1, close: nil, changePercent: nil)
        XCTAssertEqual(star.shape, .missing)
        XCTAssertNil(star.tone)
        XCTAssertNil(ShowMotion(reduceMotion: false, reduceTransparency: false).halo(radius: 10, change: star.changePercent))
        XCTAssertEqual(ConstellationModel.spoken(star, day: nil), String(format: L10n.text("%@, variation indisponible."), "Accor") + " " + StarSector.consumerServices.title + ".")
    }

    func testEverythingMissingIsUnavailableButNeverAnEmptySky() {
        let snapshot = ConstellationModel.snapshot(members: ConstellationModel.members, closes: [], caps: [:], now: ConstellationSample.reference)
        XCTAssertTrue(snapshot.isUnavailable)
        XCTAssertNil(snapshot.day)
        XCTAssertEqual(snapshot.stars.count, 40)
        XCTAssertTrue(ConstellationModel.summary(snapshot, freshness: .current, now: ConstellationSample.reference).contains(L10n.text("Indisponible")))
        XCTAssertEqual(ConstellationLayout.place(snapshot.stars, factor: 1).stars.count, 40)
    }

    func testSectorNavigationWrapsAround() {
        let filters = ConstellationModel.filters(sampleSnapshot().stars)
        XCTAssertEqual(filters.count, 13)
        XCTAssertNil(filters[0])
        XCTAssertEqual(filters[1], .industrials)
        XCTAssertFalse(filters.contains(.others))
        XCTAssertEqual(ConstellationModel.move(0, by: 1, count: filters.count), 1)
        XCTAssertEqual(ConstellationModel.move(12, by: 1, count: filters.count), 0)
        XCTAssertEqual(ConstellationModel.move(0, by: -1, count: filters.count), 12)
        XCTAssertEqual(ConstellationModel.move(0, by: 1, count: 0), 0)
    }

    func testSectorTableCoversEveryMemberFromItsSource() {
        let members = Set(ConstellationModel.members.map(\.symbol))
        XCTAssertEqual(members.count, 40)
        XCTAssertEqual(Set(StarSector.table.keys), members)
        XCTAssertFalse(StarSector.table.values.contains(.others))
        XCTAssertEqual(StarSector.of("AAPL"), .others)
        XCTAssertEqual(StarSector.table.values.filter { $0 == .industrials }.count, 12)
        XCTAssertEqual(Set(StarSector.table.values).count, 12)
    }

    func testVoiceOverSummaryAndStarLabels() throws {
        let snapshot = sampleSnapshot()
        let census = ConstellationModel.census(snapshot.stars)
        XCTAssertEqual(census, StarCensus(rise: 28, fall: 11, flat: 1, missing: 0))
        let summary = ConstellationModel.summary(snapshot, freshness: .current, now: ConstellationSample.reference)
        XCTAssertTrue(summary.hasPrefix(L10n.text("La Constellation") + ". CAC 40."))
        XCTAssertTrue(summary.contains(String(format: L10n.text("%@ en hausse"), "28")))
        XCTAssertTrue(summary.contains(String(format: L10n.text("%@ sans variation"), "1")))
        XCTAssertTrue(summary.contains(L10n.text("Taille\u{00A0}: capitalisation")))
        let late = ConstellationModel.summary(snapshot, freshness: .late(since: ConstellationSample.reference), now: ConstellationSample.reference.addingTimeInterval(900))
        XCTAssertTrue(late.contains(try XCTUnwrap(DataFreshness.lateText(.late(since: ConstellationSample.reference), now: ConstellationSample.reference.addingTimeInterval(900)))))
        let lvmh = try XCTUnwrap(snapshot.stars.first { $0.symbol == "MC.PA" })
        let spoken = ConstellationModel.spoken(lvmh, day: snapshot.day)
        XCTAssertTrue(spoken.hasPrefix("LVMH, "))
        XCTAssertTrue(spoken.contains(StarSector.consumerCyclical.title))
    }

    func testCatalogKeysAreTranslatedWithoutDigits() throws {
        try CatalogFixture.assertTranslated(StarSector.allCases.map(\.title) + [
            "La Constellation", "Tous les secteurs", "%@ en hausse", "%@ en baisse", "%@ sans variation", "%@ sans cours",
            "Cours de clôture du\u{00A0}%@", "Taille\u{00A0}: capitalisation", "Éclat\u{00A0}: variation à la clôture",
            "Gauche et droite\u{00A0}: secteur", "Clic\u{00A0}: valeurs exactes", "Valeurs exactes", "Capitalisation",
            "Capitalisation indisponible", "Variation", "Cours de clôture", "Étoiles", "%@, variation indisponible.",
            "%1$@, en hausse de\u{00A0}%2$@, cours de clôture du\u{00A0}%3$@.", "%1$@, en baisse de\u{00A0}%2$@, cours de clôture du\u{00A0}%3$@.",
            "%1$@, stable, cours de clôture du\u{00A0}%2$@.", "Données publiques Yahoo Finance, différées, à titre d’information seulement", "Indisponible", "Chargement des cours…",
            "Données en retard · dernière mise à jour à\u{00A0}%@",
        ])
    }

    func testReducedMotionAndReducedTransparency() {
        let normal = ShowMotion(reduceMotion: false, reduceTransparency: false)
        let halo = normal.halo(radius: 10, change: -3)
        XCTAssertEqual(halo?.radius ?? 0, 39, accuracy: 1e-9)
        XCTAssertEqual(halo?.opacity ?? 0, 1, accuracy: 1e-9)
        XCTAssertNil(normal.halo(radius: 10, change: 0.004))
        XCTAssertEqual(normal.duration(1.2), 1.2)
        XCTAssertEqual(normal.outline, 0)

        let still = ShowMotion(reduceMotion: true, reduceTransparency: false)
        XCTAssertEqual(still.duration(1.2), 0)
        XCTAssertEqual(still.duration(0.4), 0)
        XCTAssertFalse(still.twinkles)
        XCTAssertFalse(normal.twinkles)

        let solid = ShowMotion(reduceMotion: false, reduceTransparency: true)
        XCTAssertNil(solid.halo(radius: 10, change: 2))
        XCTAssertEqual(solid.outline, 2)
    }

    func testNoAdviceWordsInWhatIsShownOrSpoken() {
        let snapshot = sampleSnapshot()
        var texts = [ConstellationModel.summary(snapshot, freshness: .current, now: ConstellationSample.reference)]
        texts += snapshot.stars.map { ConstellationModel.spoken($0, day: snapshot.day) }
        texts += ConstellationModel.filters(snapshot.stars).map(ConstellationModel.filterTitle)
        for text in texts {
            for word in CatalogFixture.adviceWords {
                XCTAssertFalse(text.lowercased().contains(word), text)
            }
        }
    }

    func testSampleHasFortyFixedValuesWithTheRequiredCases() {
        let snapshot = sampleSnapshot()
        XCTAssertEqual(ConstellationSample.changes.count, 40)
        XCTAssertEqual(snapshot.stars.filter { $0.marketCap == nil }.count, 3)
        XCTAssertTrue(snapshot.stars.contains { $0.shape == .dot })
        XCTAssertTrue(snapshot.stars.contains { ($0.changePercent ?? 0) > 3 })
        XCTAssertTrue(snapshot.stars.contains { ($0.changePercent ?? 0) < -2.5 })
        XCTAssertEqual(dayMonth(snapshot.day ?? .distantPast), [1, 12])
    }

    func testSparkDailyParserKeepsEachSymbolApart() {
        let item: (String, [Any]) -> [String: Any] = { symbol, closes in
            ["symbol": symbol, "response": [["timestamp": [NSNumber(value: 10), NSNumber(value: 20)], "indicators": ["quote": [["close": closes]]]]]]
        }
        let payload: [String: Any] = ["spark": ["result": [
            item("MC.PA", [NSNumber(value: 600), NSNumber(value: 612)]),
            item("OR.PA", [NSNull(), NSNumber(value: 380)]),
        ]]]
        let parsed = MarketClose.parseSparkDaily(payload, receivedAt: Date(timeIntervalSince1970: 30))
        XCTAssertEqual(parsed.map(\.symbol), ["MC.PA"])
        XCTAssertEqual(parsed.first?.points.map(\.close), [600, 612])
    }

    func testDebugLaunchArgumentsForceSampleMotionTransparencyAndState() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        XCTAssertEqual(ShowOverrides.read(defaults), ShowOverrides())
        defaults.set(true, forKey: ShowOverrides.sampleKey)
        defaults.set(true, forKey: ShowOverrides.reduceMotionKey)
        defaults.set(true, forKey: ShowOverrides.reduceTransparencyKey)
        defaults.set("late", forKey: ShowOverrides.stateKey)
        XCTAssertEqual(ShowOverrides.read(defaults), ShowOverrides(sample: true, reduceMotion: true, reduceTransparency: true, state: .late))
        defaults.set("unavailable", forKey: ShowOverrides.stateKey)
        XCTAssertEqual(ShowOverrides.read(defaults).state, .unavailable)
        defaults.set("autre", forKey: ShowOverrides.stateKey)
        XCTAssertNil(ShowOverrides.read(defaults).state)
    }

    // MARK: - Fixtures

    private func sampleSnapshot() -> ConstellationSnapshot {
        let symbols = ConstellationModel.members.map(\.symbol)
        return ConstellationModel.snapshot(
            members: ConstellationModel.members,
            closes: ConstellationSample.closes(symbols: symbols),
            caps: ConstellationSample.caps,
            now: ConstellationSample.reference
        )
    }

    private func closes(_ symbol: String, _ days: [(Int, Int, Double)]) -> DailyCloses {
        DailyCloses(
            symbol: symbol,
            points: days.map { month, day, close in QuotePoint(time: paris(month, day, 9, 0).timeIntervalSince1970, close: close) },
            receivedAt: paris(12, 2, 15, 0)
        )
    }

    private func paris(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CloseMarket.paris.timeZone
        return calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    private func dayMonth(_ date: Date) -> [Int] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CloseMarket.paris.timeZone
        let parts = calendar.dateComponents([.day, .month], from: date)
        return [parts.day ?? 0, parts.month ?? 0]
    }
}

@MainActor
extension ConstellationTests {
    func testMenuClosesThePanelThenLeaves() {
        let session = Session()
        session.play(.constellation, from: .gallery)
        session.openPanel()
        XCTAssertTrue(session.showPanel)
        let press = ContinuousClock().now
        XCTAssertTrue(session.leaveShowOnce(at: press))
        XCTAssertFalse(session.showPanel, "le premier Menu ferme le panneau")
        XCTAssertEqual(session.screen, .sleep(.constellation), "le même Menu ne quitte pas")
        XCTAssertFalse(session.leaveShowOnce(at: press.advanced(by: .milliseconds(200))))
        XCTAssertEqual(session.screen, .sleep(.constellation))
        XCTAssertTrue(session.leaveShowOnce(at: press.advanced(by: MenuGate.window)))
        XCTAssertEqual(session.screen, .gallery, "le Menu suivant quitte vers l’écran d’origine")
    }
}
