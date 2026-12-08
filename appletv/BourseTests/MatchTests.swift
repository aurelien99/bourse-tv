import XCTest
@testable import Bourse

final class MatchTests: XCTestCase {
    private var suite = ""

    override func setUp() {
        suite = "bourse-match-\(UUID().uuidString)"
        FormatStore.defaults = UserDefaults(suiteName: suite) ?? .standard
    }

    override func tearDown() {
        UserDefaults().removePersistentDomain(forName: suite)
        FormatStore.defaults = .standard
    }

    func testDuelTableMatchesEachFavoriteToTheIndexOfItsPlace() {
        XCTAssertEqual(MatchDuels.index(for: "MC.PA"), "^FCHI")
        XCTAssertEqual(MatchDuels.index(for: "AAPL"), "^GSPC")
        XCTAssertEqual(MatchDuels.index(for: "SPCX"), "^GSPC")
        XCTAssertEqual(
            MatchDuels.duels(favorites: ["AAPL", "MC.PA"]),
            [Duel(left: "AAPL", right: "^GSPC"), Duel(left: "MC.PA", right: "^FCHI"), Duel(left: "^FCHI", right: "^GSPC")]
        )
    }

    func testFavoritesWithoutDuelAreSkippedAndTheIndexDuelAlwaysExists() {
        for symbol in ["^FCHI", "^GSPC", "BTC-USD", "EURUSD=X", "MT.AS", "7203.T", "BRK-B", ".PA", ""] {
            XCTAssertNil(MatchDuels.index(for: symbol), symbol)
        }
        XCTAssertEqual(MatchDuels.duels(favorites: ["BTC-USD", "MT.AS", "^GSPC", "EURUSD=X"]), [MatchDuels.indices])
        XCTAssertEqual(MatchDuels.duels(favorites: []), [MatchDuels.indices])
        XCTAssertEqual(MatchDuels.duels(favorites: ["AAPL", "AAPL"]).count, 2)
    }

    func testParisIsNeverShownInSession() throws {
        let morning = paris(12, 1, 11, 0)
        let camp = try XCTUnwrap(MatchModel.camp(symbol: "MC.PA", daily: MatchSample.daily("MC.PA"), intraday: fiveMinutes("MC.PA", until: morning), now: morning))
        guard case .close(let day) = camp.clock else { return XCTFail("Paris montré en séance") }
        XCTAssertEqual(dayMonth(day), [30, 11])
        XCTAssertEqual(camp.change, -0.3, accuracy: 1e-9)
        XCTAssertFalse(camp.trace.isEmpty)
        XCTAssertTrue(camp.trace.allSatisfy { dayMonth(Date(timeIntervalSince1970: $0.time)) == [30, 11] }, "le tracé est celui de la dernière séance close")
        XCTAssertEqual(MatchModel.clockLine(camp), String(format: L10n.text("Cours de clôture du\u{00A0}%@"), MarketFormat.sessionDay(day)))

        let index = try XCTUnwrap(MatchModel.camp(symbol: "^FCHI", daily: MatchSample.daily("^FCHI"), intraday: MatchSample.fiveMinutes("^FCHI"), now: MatchSample.reference))
        guard case .close = index.clock else { return XCTFail("le CAC 40 doit rester à sa clôture") }
    }

    func testNewYorkInSessionShowsItsLastPriceWithItsTime() throws {
        let camp = try XCTUnwrap(sampleCamp("^GSPC"))
        guard case .live(let at) = camp.clock else { return XCTFail("New York devrait être en séance") }
        XCTAssertEqual(at, MatchSample.reference)
        XCTAssertEqual(camp.change, 0.41, accuracy: 1e-9)
        XCTAssertEqual(MatchModel.clockLine(camp), String(format: L10n.text("Cours de\u{00A0}%@"), MarketFormat.clock(at).time))
        XCTAssertTrue(camp.trace.allSatisfy { dayMonth(Date(timeIntervalSince1970: $0.time)) == [1, 12] })
    }

    func testNewYorkBeforeTheOpenAndAfterTheCloseStaysAtItsClose() throws {
        let early = newYork(12, 1, 9, 0)
        let before = try XCTUnwrap(MatchModel.camp(symbol: "^GSPC", daily: MatchSample.daily("^GSPC"), intraday: fiveMinutes("^GSPC", until: early), now: early))
        guard case .close(let previous) = before.clock else { return XCTFail() }
        XCTAssertEqual(dayMonth(previous), [30, 11])

        let late = newYork(12, 1, 16, 15)
        let after = try XCTUnwrap(MatchModel.camp(symbol: "^GSPC", daily: MatchSample.daily("^GSPC"), intraday: MatchSample.fiveMinutes("^GSPC"), now: late))
        guard case .close(let day) = after.clock else { return XCTFail() }
        XCTAssertEqual(dayMonth(day), [1, 12])
    }

    func testDifferentHoursBannerKeepsTheDuel() throws {
        let state = sampleState(MatchDuels.indices)
        let left = try XCTUnwrap(state.left)
        let right = try XCTUnwrap(state.right)
        XCTAssertTrue(state.differentHours)
        XCTAssertEqual(state.leader, .left)
        XCTAssertEqual(MatchModel.banner(state), String(format: L10n.text("Horaires différents\u{00A0}: %1$@, %2$@"), MatchModel.bannerPart(left), MatchModel.bannerPart(right)))
        XCTAssertTrue(MatchModel.bannerPart(left).hasPrefix("CAC 40"))
        XCTAssertTrue(MatchModel.bannerPart(right).hasPrefix("S&P 500"))
        XCTAssertNil(MatchModel.banner(sampleState(Duel(left: "MC.PA", right: "^FCHI"))))
        XCTAssertNil(MatchModel.banner(sampleState(Duel(left: "AAPL", right: "^GSPC"))))
    }

    func testTraceKeepsOnlyTheCommonWindow() throws {
        let state = sampleState(MatchDuels.indices)
        let window = try XCTUnwrap(state.window)
        XCTAssertEqual(Date(timeIntervalSince1970: window.start), paris(12, 1, 15, 30))
        XCTAssertEqual(Date(timeIntervalSince1970: window.end), paris(12, 1, 17, 25))
        XCTAssertFalse(state.leftTrace.isEmpty)
        XCTAssertFalse(state.rightTrace.isEmpty)
        for point in state.leftTrace + state.rightTrace {
            XCTAssertTrue((window.start...window.end).contains(point.time))
        }
        XCTAssertEqual(MatchModel.windowLine(state), String(format: L10n.text("Tracé commun de\u{00A0}%1$@ à\u{00A0}%2$@"), MarketFormat.clock(Date(timeIntervalSince1970: window.start)).time, MarketFormat.clock(Date(timeIntervalSince1970: window.end)).time))
    }

    func testSessionsThatNeverMeetDrawNothingAndCountNoLeadChange() {
        let state = sampleState(Duel(left: "OR.PA", right: "^FCHI"))
        XCTAssertNotNil(state.left)
        XCTAssertNotNil(state.right)
        XCTAssertNil(state.window)
        XCTAssertTrue(state.leftTrace.isEmpty && state.rightTrace.isEmpty)
        XCTAssertTrue(state.leadChanges.isEmpty)
        XCTAssertNil(MatchModel.leadChangesLine(state))
        XCTAssertEqual(MatchModel.windowLine(state), L10n.text("Aucune fenêtre commune\u{00A0}: dernières clôtures"))
        XCTAssertTrue(state.differentHours)
    }

    func testLeadChangesAreCountedOnSharedInstants() {
        let left = trace([0.2, -0.1, 0.3, 0.3, -0.5])
        let right = trace([0, 0, 0, 0, 0])
        let window = MatchModel.window(left, right)
        XCTAssertEqual(MatchModel.leadChanges(left, right, in: window), [60, 120, 240])
        XCTAssertEqual(MatchModel.leadChanges(left, right, in: TimeWindow(start: 120, end: 180)), [], "seuls les instants de la fenêtre comptent")
        XCTAssertEqual(MatchModel.leadChanges(left, trace([0, 0, 0], start: 600), in: window), [], "pas d’instant commun, aucun changement")
        XCTAssertEqual(sampleState(Duel(left: "MC.PA", right: "^FCHI")).leadChanges.count, 4)
    }

    func testATieNeverStartsALeadChange() {
        let right = trace([0, 0, 0, 0, 0, 0])
        XCTAssertEqual(MatchModel.leadChanges(trace([0.004, 0.2, 0.001, 0.3, -0.003, -0.2]), right, in: TimeWindow(start: 0, end: 300)), [300])
        XCTAssertEqual(MatchModel.leadChanges(trace([0, 0.004, -0.2, -0.3, 0.002, -0.1]), right, in: TimeWindow(start: 0, end: 300)), [])
        XCTAssertEqual(MatchModel.leadChanges(trace([0.2, 0, 0.2, 0, 0.3, 0]), right, in: TimeWindow(start: 0, end: 300)), [])
    }

    func testTieUsesTheGapRoundedToTwoDecimals() {
        XCTAssertNil(MatchModel.leader(0.413, 0.41))
        XCTAssertNil(MatchModel.leader(-0.004, 0))
        XCTAssertEqual(MatchModel.leader(0.416, 0.41), .left)
        XCTAssertEqual(MatchModel.leader(-0.5, 0.2), .right)
        XCTAssertEqual(MatchModel.gap(-0.004, 0), 0)
        XCTAssertFalse(MatchModel.gap(-0.004, 0).sign == .minus)
        let tie = sampleState(Duel(left: "AAPL", right: "^GSPC"))
        XCTAssertTrue(tie.isTie)
        XCTAssertEqual(tie.gap, 0)
        XCTAssertTrue(MatchModel.spoken(tie, freshness: .current, now: MatchSample.reference).contains(L10n.text("Égalité")))
    }

    func testNoPointIsInvented() throws {
        let day = MatchSample.daily("^GSPC")
        var series = try XCTUnwrap(MatchSample.fiveMinutes("^GSPC"))
        let today = series.points.filter { dayMonth(Date(timeIntervalSince1970: $0.time)) == [1, 12] }
        series.points.append(QuotePoint(time: (today.last?.time ?? 0) - 150, close: .nan))
        series.points.append(QuotePoint(time: (today.last?.time ?? 0) - 120, close: 0))
        let camp = try XCTUnwrap(MatchModel.camp(symbol: "^GSPC", daily: day, intraday: series, now: MatchSample.reference))
        XCTAssertEqual(camp.trace.map(\.time), today.map(\.time))

        let bare = try XCTUnwrap(MatchModel.camp(symbol: "MC.PA", daily: MatchSample.daily("MC.PA"), intraday: nil, now: MatchSample.reference))
        XCTAssertTrue(bare.trace.isEmpty)
        let state = MatchModel.state(duel: Duel(left: "MC.PA", right: "^FCHI"), left: bare, right: sampleCamp("^FCHI"))
        XCTAssertNil(state.window)
        XCTAssertEqual(MatchModel.windowLine(state), L10n.text("Tracé indisponible"))
        XCTAssertNil(MatchModel.camp(symbol: "MC.PA", daily: nil, intraday: MatchSample.fiveMinutes("MC.PA"), now: MatchSample.reference))
    }

    func testToneFollowsTheRoundingAndChineseRed() throws {
        var camp = try XCTUnwrap(sampleCamp("MC.PA"))
        XCTAssertEqual(camp.tone, .rise)
        camp.change = 0.004
        XCTAssertEqual(camp.tone, .flat)
        camp.change = -0.5
        XCTAssertEqual(camp.tone, .fall)
        XCTAssertTrue(ColorConvention.risesInRed(language: "zh-Hans"))
        XCTAssertFalse(ColorConvention.risesInRed(language: "ja"))
    }

    func testDuelNavigationWrapsAround() {
        let count = MatchDuels.duels(favorites: MatchSample.favorites).count
        XCTAssertEqual(count, 4)
        XCTAssertEqual(MatchModel.move(3, by: 1, count: count), 0)
        XCTAssertEqual(MatchModel.move(0, by: -1, count: count), 3)
        XCTAssertEqual(MatchModel.move(1, by: 1, count: count), 2)
        XCTAssertEqual(MatchModel.move(0, by: 1, count: 1), 0)
    }

    func testVoiceOverSentenceSaysWhoLeadsByHowMuchAndHowOften() throws {
        let state = sampleState(Duel(left: "MC.PA", right: "^FCHI"))
        XCTAssertEqual(state.leader, .left)
        let gap = try XCTUnwrap(state.gap)
        XCTAssertEqual(gap, 0.34, accuracy: 1e-9)
        let spoken = MatchModel.spoken(state, freshness: .current, now: MatchSample.reference)
        XCTAssertTrue(spoken.hasPrefix(L10n.text("Le Match") + ". " + String(format: L10n.text("%1$@ contre %2$@"), "MC", "CAC 40") + "."))
        XCTAssertTrue(spoken.contains(String(format: L10n.text("%1$@ en tête. Écart en points de pourcentage\u{00A0}: %2$@."), "MC", MatchModel.gapText(gap))))
        XCTAssertTrue(spoken.contains(try XCTUnwrap(MatchModel.leadChangesLine(state))))
        let late = MatchModel.spoken(state, freshness: .late(since: MatchSample.reference), now: MatchSample.reference.addingTimeInterval(600))
        XCTAssertTrue(late.contains(try XCTUnwrap(DataFreshness.lateText(.late(since: MatchSample.reference), now: MatchSample.reference.addingTimeInterval(600)))))
    }

    func testUnavailableIsExplainedNeverEmpty() throws {
        let none = MatchModel.state(duel: MatchDuels.indices, left: nil, right: nil)
        XCTAssertTrue(none.isUnavailable)
        XCTAssertNil(none.leader)
        XCTAssertNil(none.gap)
        let text = try XCTUnwrap(MatchModel.unavailableText(none))
        XCTAssertEqual(text, String(format: L10n.text("Indisponible\u{00A0}: aucun cours reçu pour %1$@ ni pour %2$@"), "CAC 40", "S&P 500"))
        XCTAssertTrue(MatchModel.spoken(none, freshness: .current, now: MatchSample.reference).contains(text))
        let half = MatchModel.state(duel: MatchDuels.indices, left: sampleCamp("^FCHI"), right: nil)
        XCTAssertFalse(half.isUnavailable)
        XCTAssertNil(half.leader)
        XCTAssertFalse(half.isTie)
        XCTAssertEqual(MatchModel.unavailableText(half), String(format: L10n.text("Indisponible\u{00A0}: aucun cours reçu pour %@"), "S&P 500"))
    }

    func testCatalogKeysAreTranslatedWithoutDigits() throws {
        try CatalogFixture.assertTranslated([
            "Le Match", "%1$@ contre %2$@", "En tête", "Égalité", "Écart en points de pourcentage",
            "Cours de\u{00A0}%@", "Cours de clôture du\u{00A0}%@", "Horaires différents\u{00A0}: %1$@, %2$@",
            "%1$@ clôture du\u{00A0}%2$@", "%1$@ cours de\u{00A0}%2$@", "Tracé commun de\u{00A0}%1$@ à\u{00A0}%2$@",
            "Aucune fenêtre commune\u{00A0}: dernières clôtures", "Tracé indisponible", "Changements de tête\u{00A0}: %@",
            "Variation depuis la clôture précédente", "Gauche et droite\u{00A0}: autre duel", "Clic\u{00A0}: valeurs exactes",
            "Indisponible\u{00A0}: aucun cours reçu pour %1$@ ni pour %2$@", "Indisponible\u{00A0}: aucun cours reçu pour %@",
            "%1$@ en tête. Écart en points de pourcentage\u{00A0}: %2$@.",
            "%1$@, en hausse de\u{00A0}%2$@, cours de\u{00A0}%3$@.", "%1$@, en baisse de\u{00A0}%2$@, cours de\u{00A0}%3$@.",
            "%1$@, stable, cours de\u{00A0}%2$@.", "Valeurs exactes", "Variation", "Cours", "Clôture précédente", "Heure",
            "Données publiques Yahoo Finance, différées, à titre d’information seulement", "Chargement des cours…", "Indisponible",
        ])
    }

    func testReducedMotionDrawsTheTraceAtOnceAndReducedTransparencyIsSolid() {
        let normal = ShowMotion(reduceMotion: false, reduceTransparency: false)
        XCTAssertEqual(normal.duration(2.4), 2.4)
        XCTAssertEqual(normal.duration(0.7), 0.7)
        XCTAssertLessThan(normal.panelOpacity, 1)
        let still = ShowMotion(reduceMotion: true, reduceTransparency: false)
        XCTAssertEqual(still.duration(2.4), 0)
        XCTAssertEqual(still.duration(0.7), 0)
        XCTAssertEqual(still.duration(0.3), 0)
        XCTAssertEqual(ShowMotion(reduceMotion: false, reduceTransparency: true).panelOpacity, 1)
    }

    func testNoAdviceWordsInWhatIsShownOrSpoken() {
        var texts: [String] = []
        for duel in MatchDuels.duels(favorites: MatchSample.favorites) {
            let state = sampleState(duel)
            texts.append(MatchModel.spoken(state, freshness: .current, now: MatchSample.reference))
            texts += [MatchModel.banner(state), MatchModel.windowLine(state), MatchModel.leadChangesLine(state), MatchModel.unavailableText(state)].compactMap { $0 }
        }
        for text in texts {
            for word in CatalogFixture.adviceWords + ["gagne", "perd", "signal"] {
                XCTAssertFalse(text.lowercased().contains(word), text)
            }
        }
    }

    func testSampleCoversTheFourRequiredDuels() {
        let states = MatchDuels.duels(favorites: MatchSample.favorites).map(sampleState)
        XCTAssertTrue(states.contains { $0.leadChanges.count >= 2 })
        XCTAssertTrue(states.contains { $0.left != nil && $0.right != nil && $0.window == nil })
        XCTAssertTrue(states.contains(where: \.isTie))
        XCTAssertTrue(states.contains { state in
            guard case .close? = state.left?.clock, case .live? = state.right?.clock else { return false }
            return MatchModel.market(for: state.duel.left) == .paris && MatchModel.market(for: state.duel.right) == .newYork
        })
        XCTAssertFalse(states.contains(where: \.isUnavailable))
    }

    func testIntradayParserKeepsOnlyRealPoints() {
        let payload: [String: Any] = ["chart": ["result": [[
            "timestamp": [NSNumber(value: 300), NSNumber(value: 600), NSNumber(value: 900)],
            "indicators": ["quote": [["close": [NSNumber(value: 10), NSNull(), NSNumber(value: 11)]]]],
        ]]]]
        let parsed = MarketClose.parseIntraday(payload, symbol: "AAPL", receivedAt: Date(timeIntervalSince1970: 1000))
        XCTAssertEqual(parsed?.points.map(\.time), [300, 900])
        XCTAssertEqual(parsed?.symbol, "AAPL")
    }

    // MARK: - Fixtures

    private func sampleCamp(_ symbol: String) -> MatchCamp? {
        MatchModel.camp(symbol: symbol, daily: MatchSample.daily(symbol), intraday: MatchSample.fiveMinutes(symbol), now: MatchSample.reference)
    }

    private func sampleState(_ duel: Duel) -> DuelState {
        MatchModel.state(duel: duel, left: sampleCamp(duel.left), right: sampleCamp(duel.right))
    }

    private func fiveMinutes(_ symbol: String, until end: Date) -> IntradayCloses? {
        guard var series = MatchSample.fiveMinutes(symbol) else { return nil }
        series.points = series.points.filter { $0.time <= end.timeIntervalSince1970 }
        return series
    }

    private func trace(_ changes: [Double], start: TimeInterval = 0) -> [TracePoint] {
        changes.enumerated().map { TracePoint(time: start + Double($0.offset) * 60, change: $0.element) }
    }

    private func paris(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        date(month, day, hour, minute, CloseMarket.paris.timeZone)
    }

    private func newYork(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        date(month, day, hour, minute, CloseMarket.newYork.timeZone)
    }

    private func date(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int, _ zone: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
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
extension MatchTests {
    func testMenuClosesThePanelThenLeaves() {
        let session = Session()
        session.play(.match, from: .gallery)
        session.openPanel()
        XCTAssertTrue(session.showPanel)
        let press = ContinuousClock().now
        XCTAssertTrue(session.leaveShowOnce(at: press))
        XCTAssertFalse(session.showPanel, "le premier Menu ferme le panneau")
        XCTAssertEqual(session.screen, .sleep(.match), "le même Menu ne quitte pas")
        XCTAssertFalse(session.leaveShowOnce(at: press.advanced(by: .milliseconds(200))))
        XCTAssertEqual(session.screen, .sleep(.match))
        XCTAssertTrue(session.leaveShowOnce(at: press.advanced(by: MenuGate.window)))
        XCTAssertEqual(session.screen, .gallery, "le Menu suivant quitte vers l’écran d’origine")
    }
}
