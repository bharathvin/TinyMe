import XCTest
@testable import RoutineCore

final class WanderPlanTests: XCTestCase {
    let start = Date(timeIntervalSince1970: 1000)
    func testClampsToVisibleBoundsAndNeverOvershoots() {
        let plan = WanderPlan(startX: -50, targetX: 900, bounds: 0...400, started: start, speed: 40)
        XCTAssertEqual(plan.position(at: start.addingTimeInterval(-1)), 0)
        XCTAssertEqual(plan.position(at: start.addingTimeInterval(5)), 200, accuracy: 0.001)
        XCTAssertEqual(plan.position(at: start.addingTimeInterval(100)), 400)
        XCTAssertTrue(plan.isFinished(at: start.addingTimeInterval(100)))
    }
    func testLeftwardMotionAndZeroWidthScreenRange() {
        let plan = WanderPlan(startX: 300, targetX: 100, bounds: 0...400, started: start, speed: 40)
        XCTAssertEqual(plan.position(at: start.addingTimeInterval(2.5)), 200, accuracy: 0.001)
        XCTAssertFalse(plan.isFinished(at: start.addingTimeInterval(2.5)))
        let narrow = WanderPlan(startX: 300, targetX: -100, bounds: 5...5, started: start)
        XCTAssertEqual(narrow.position(at: start.addingTimeInterval(20)), 5)
    }

    func testFootstepsFollowTravelInBothDirectionsAndScaleWithTheCharacter() {
        let right = WanderPlan(startX: 0, targetX: 120, bounds: 0...120, started: start, speed: 30)
        let left = WanderPlan(startX: 120, targetX: 0, bounds: 0...120, started: start, speed: 30)
        let mid = start.addingTimeInterval(2)
        XCTAssertEqual(right.stridePhase(at: mid, scale: 1), 0.5, accuracy: 0.001)
        XCTAssertEqual(right.stridePhase(at: mid, scale: 1.25), 0.2, accuracy: 0.001)
        XCTAssertEqual(right.stridePhase(at: mid, scale: 1), left.stridePhase(at: mid, scale: 1))
        XCTAssertEqual(right.stridePhase(at: start.addingTimeInterval(9), scale: 1), 0)
        XCTAssertLessThan(right.stridePhase(at: start.addingTimeInterval(0.2), scale: 1), 0.05)
    }
}
