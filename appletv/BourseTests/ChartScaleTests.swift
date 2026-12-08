import XCTest
@testable import Bourse

final class ChartScaleTests: XCTestCase {
    func testCurveTicksAndPreviousCloseShareOneScale() {
        let closes = [381.2, 390.4, 386.0]
        let baseline = 405.0
        let scale = ChartScale.make(closes: closes, baseline: baseline)
        XCTAssertNotNil(scale)
        guard let scale else { return }

        XCTAssertEqual(scale.low, scale.ticks.first)
        XCTAssertEqual(scale.high, scale.ticks.last)
        for value in closes + [baseline] {
            XCTAssertTrue(scale.contains(value), "\(value) sort de \(scale.low)...\(scale.high)")
        }
        XCTAssertEqual(scale.fraction(scale.low), 0, accuracy: 0.000_001)
        XCTAssertEqual(scale.fraction(scale.high), 1, accuracy: 0.000_001)

        let steps = zip(scale.ticks, scale.ticks.dropFirst()).map { $1 - $0 }
        XCTAssertFalse(steps.isEmpty)
        for step in steps {
            XCTAssertTrue(ChartScale.isNiceStep(step), "pas \(step) non arrondi")
            XCTAssertEqual(step, steps[0], accuracy: 0.000_001)
        }
    }

    func testFlatSeriesStillHasRoom() {
        let scale = ChartScale.make(closes: [10, 10], baseline: 10)
        XCTAssertNotNil(scale)
        guard let scale else { return }
        XCTAssertLessThan(scale.low, 10)
        XCTAssertGreaterThan(scale.high, 10)
        XCTAssertTrue(scale.contains(10))
        XCTAssertEqual(scale.low, scale.ticks.first)
        XCTAssertEqual(scale.high, scale.ticks.last)
    }

    func testBaselineInsideTheCloseRangeStaysOnTheScale() {
        let scale = ChartScale.make(closes: [100, 110], baseline: 104)
        XCTAssertNotNil(scale)
        guard let scale else { return }
        XCTAssertTrue(scale.contains(100))
        XCTAssertTrue(scale.contains(110))
        XCTAssertTrue(scale.contains(104))
        XCTAssertLessThanOrEqual(scale.low, 100)
        XCTAssertGreaterThanOrEqual(scale.high, 110)
    }
}
