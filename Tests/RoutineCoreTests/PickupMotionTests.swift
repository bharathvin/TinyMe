import XCTest
@testable import RoutineCore

final class PickupMotionTests: XCTestCase {
    func testSwingsThroughCenterAndOnlyBlinksBriefly() {
        let cycle = (0..<360).map { PickupMotion(elapsed: Double($0) / 100) }
        XCTAssertEqual(cycle.filter { $0.frame == 3 }.count, 10)
        let changes = cycle.reduce(into: [Int]()) { poses, moment in
            if poses.last != moment.frame { poses.append(moment.frame) }
        }
        XCTAssertEqual(changes, [0,1,2,1,3,0,4,5,4,0,1,2,1,0,4,5,4,0])
        for pose in cycle {
            XCTAssertLessThanOrEqual(abs(pose.tilt), 4)
            XCTAssertTrue((0...5).contains(pose.drop))
            XCTAssertTrue((0...1).contains(pose.surprise))
        }
        XCTAssertEqual(cycle.last?.surprise, 0)
    }

    func testReduceMotionAndInvalidTimeHoldOpenEyes() {
        let still = PickupMotion(elapsed: 0)
        for t in [Double.nan, -.infinity, .infinity, -1, 0.8, 1.2, 300] {
            XCTAssertEqual(PickupMotion(elapsed: t, still: true), still)
            if !t.isFinite { XCTAssertEqual(PickupMotion(elapsed: t), still) }
        }
        XCTAssertEqual(still.frame, 0)
        XCTAssertEqual(still.tilt, 0)
        XCTAssertEqual(still.drop, 0)
    }
}
