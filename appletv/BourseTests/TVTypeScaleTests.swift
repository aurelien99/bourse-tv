import XCTest
@testable import Bourse

final class TVTypeScaleTests: XCTestCase {
    func testFloorIsTwentyThreePoints() {
        XCTAssertEqual(TVTypeScale.points(20, factor: 1), 23)
        XCTAssertEqual(TVTypeScale.points(23, factor: 0.82), 23)
    }

    func testLargeTextGrowsButStaysRounded() {
        XCTAssertEqual(TVTypeScale.points(29, factor: 1), 29)
        XCTAssertEqual(TVTypeScale.points(29, factor: TVTypeScale.factor(level: 6)), 39)
    }
}
