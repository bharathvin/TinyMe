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
}
