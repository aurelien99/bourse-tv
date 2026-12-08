import XCTest
@testable import Bourse

@MainActor
final class ShowExitTests: XCTestCase {
    func testEachShowOpenedFromTheGalleryReturnsThere() {
        let session = Session()
        var modes: [SleepMode] = []
        for concrete in ConcreteMode.allCases {
            let mode = SleepMode(rawValue: concrete.rawValue)
            XCTAssertNotNil(mode, concrete.rawValue)
            if let mode { modes.append(mode) }
        }
        XCTAssertEqual(modes.count, 8)
        modes += [.constellation, .match]
        for mode in modes {
            session.play(mode, from: .gallery)
            XCTAssertEqual(session.screen, .sleep(mode), mode.rawValue)
            XCTAssertEqual(session.showOrigin, .gallery, mode.rawValue)
            XCTAssertTrue(session.leaveShowOnce())
            XCTAssertEqual(session.screen, .gallery, mode.rawValue)
        }
    }

    func testShuffleReturnsToTheOrigin() {
        let session = Session()
        session.play(.shuffle, from: .gallery, favorites: ["AAPL"])
        XCTAssertEqual(session.shuffleStage, .shows)
        XCTAssertTrue(session.leaveShowOnce())
        XCTAssertEqual(session.screen, .gallery)

        session.play(.shuffle, from: .home, favorites: ["AAPL"])
        XCTAssertTrue(session.leaveShowOnce())
        XCTAssertEqual(session.screen, .home)
    }

    func testMenuFromConstellationAndMatchInShuffleStartedAtHomeReturnsHome() {
        let session = Session()
        var press = ContinuousClock().now
        for favorites in [["MC.PA"], []] {
            for target in [ShuffleStage.constellation, .match] {
                session.play(.shuffle, from: .home, favorites: favorites)
                while session.shuffleStage != target {
                    session.advanceShuffle(favorites: favorites)
                }
                XCTAssertEqual(session.screen, .sleep(.shuffle))
                session.openPanel()
                XCTAssertTrue(session.leaveShowOnce(at: press), "le premier Menu ferme le panneau")
                XCTAssertFalse(session.showPanel)
                XCTAssertEqual(session.screen, .sleep(.shuffle))
                press = press.advanced(by: MenuGate.window)
                XCTAssertTrue(session.leaveShowOnce(at: press))
                XCTAssertEqual(session.screen, .home, "\(target) avec \(favorites.count) favori")
                press = press.advanced(by: MenuGate.window)
            }
        }
    }

    func testShuffleStagesAdvanceOnlyInsideShuffle() {
        let session = Session()
        session.play(.shuffle, from: .gallery)
        XCTAssertEqual(session.shuffleStage, .constellation, "sans favori, Aléatoire commence par La Constellation")
        session.openPanel()
        session.advanceShuffle(favorites: [])
        XCTAssertEqual(session.shuffleStage, .match)
        XCTAssertFalse(session.showPanel, "le panneau ne suit pas l’étape suivante")
        session.advanceShuffle(favorites: [])
        XCTAssertEqual(session.shuffleStage, .constellation)

        session.play(.constellation, from: .gallery)
        let stage = session.shuffleStage
        session.advanceShuffle(favorites: [])
        XCTAssertEqual(session.shuffleStage, stage)
    }

    func testFirstMenuClosesThePanelAndOnlyTheNextOneLeaves() {
        let session = Session()
        for mode in [SleepMode.constellation, .match] {
            session.play(mode, from: .gallery)
            session.openPanel()
            XCTAssertTrue(session.showPanel)
            let press = ContinuousClock().now
            XCTAssertTrue(session.leaveShowOnce(at: press))
            XCTAssertFalse(session.showPanel)
            XCTAssertEqual(session.screen, .sleep(mode))
            XCTAssertFalse(session.leaveShowOnce(at: press.advanced(by: .milliseconds(100))), "le même appui reçu deux fois ne quitte pas")
            XCTAssertEqual(session.screen, .sleep(mode))
            XCTAssertTrue(session.leaveShowOnce(at: press.advanced(by: MenuGate.window)))
            XCTAssertEqual(session.screen, .gallery)
        }

        session.play(.match, from: .home)
        XCTAssertFalse(session.showPanel)
        session.openPanel()
        session.leaveToHome()
        XCTAssertFalse(session.showPanel)
        session.screen = .gallery
        session.openPanel()
        XCTAssertFalse(session.showPanel, "pas de panneau hors d’un spectacle")
    }

    func testGalleryMenuReturnsHome() {
        let session = Session()
        session.screen = .gallery
        XCTAssertTrue(session.leaveToHomeOnce())
        XCTAssertEqual(session.screen, .home)
    }

    func testShowMenuDoesNotContinueIntoTheGallery() {
        let session = Session()
        session.play(.balance, from: .home)
        let press = ContinuousClock().now
        XCTAssertTrue(session.leaveShowOnce(at: press))
        XCTAssertEqual(session.screen, .home)
        XCTAssertFalse(session.leaveToHomeOnce(at: press))
        XCTAssertEqual(session.screen, .home)

        session.play(.horizon, from: .gallery)
        let again = press.advanced(by: MenuGate.window)
        XCTAssertTrue(session.leaveShowOnce(at: again))
        XCTAssertEqual(session.screen, .gallery)
        XCTAssertFalse(session.leaveToHomeOnce(at: again))
        XCTAssertEqual(session.screen, .gallery)
        session.leaveToHome()
        XCTAssertEqual(session.screen, .home)
    }

    func testOneMenuPressDoesNotLeaveTwice() {
        let session = Session()
        session.play(.orbit, from: .gallery)
        let press = ContinuousClock().now
        XCTAssertTrue(session.leaveShowOnce(at: press))
        XCTAssertFalse(session.leaveShowOnce(at: press))
        XCTAssertEqual(session.screen, .gallery)

        session.play(.candles, from: .detail("AAPL"))
        XCTAssertTrue(session.leaveShowOnce())
        XCTAssertEqual(session.screen, .detail("AAPL"))
    }

    func testMenuGateOpensAgainAfterTheWindow() {
        var gate = MenuGate()
        let start = ContinuousClock().now
        XCTAssertTrue(gate.take(at: start))
        XCTAssertFalse(gate.take(at: start))
        XCTAssertFalse(gate.take(at: start.advanced(by: MenuGate.window - .milliseconds(1))))
        XCTAssertTrue(gate.take(at: start.advanced(by: MenuGate.window)))
        gate.arm()
        XCTAssertTrue(gate.take(at: start))
    }

    func testShowOriginKeepsHomeDetailOrGallery() {
        XCTAssertEqual(ShowOrigin.keeping(.home), .home)
        XCTAssertEqual(ShowOrigin.keeping(.detail("AAPL")), .detail("AAPL"))
        XCTAssertEqual(ShowOrigin.keeping(.gallery), .gallery)
        XCTAssertEqual(ShowOrigin.keeping(.search), .gallery)
        XCTAssertEqual(ShowOrigin.keeping(.sleep(.horizon)), .gallery)
        XCTAssertEqual(ShowOrigin.keeping(.about), .gallery)
        XCTAssertEqual(ShowOrigin.keeping(.settings), .gallery)
    }

    func testInactiveHomeDoesNotRequestUserInitiatedFocus() {
        XCTAssertFalse(HomeFocusPolicy.usesUserInitiatedDefault(false))
        XCTAssertTrue(HomeFocusPolicy.usesUserInitiatedDefault(true))
    }
}
