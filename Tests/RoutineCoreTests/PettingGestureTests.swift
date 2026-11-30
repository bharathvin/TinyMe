import XCTest
@testable import RoutineCore

final class PettingGestureTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1000)
    func testSeveralGentleStrokesTriggerOnceThenRest() {
        var gesture = PettingGesture()
        for (index, x) in [0.0, 20, 0, 20].enumerated() {
            XCTAssertFalse(gesture.sample(x: x, y: 0, at: now.addingTimeInterval(Double(index) * 0.15), eligible: true))
        }
        XCTAssertTrue(gesture.sample(x: 0, y: 0, at: now.addingTimeInterval(0.6), eligible: true))
        for (index, x) in [0.0, 20, 0, 20, 0].enumerated() {
            XCTAssertFalse(gesture.sample(x: x, y: 0, at: now.addingTimeInterval(1 + Double(index) * 0.15), eligible: true))
        }
    }
    func testHoverSinglePassAndJitterDoNotTrigger() {
        for positions in [[0.0, 0, 0, 0, 0], [0.0, 20, 40, 60, 80], [0.0, 2, 0, 2, 0]] {
            var gesture = PettingGesture()
            for (index, x) in positions.enumerated() {
                XCTAssertFalse(gesture.sample(x: x, y: 0, at: now.addingTimeInterval(Double(index) * 0.15), eligible: true))
            }
        }
    }
    func testExitOrDisabledStateClearsProgress() {
        var gesture = PettingGesture()
        for (index, x) in [0.0, 20, 0, 20].enumerated() {
            _ = gesture.sample(x: x, y: 0, at: now.addingTimeInterval(Double(index) * 0.15), eligible: true)
        }
        XCTAssertFalse(gesture.sample(x: 0, y: 0, at: now.addingTimeInterval(0.5), eligible: false))
        XCTAssertFalse(gesture.sample(x: 0, y: 0, at: now.addingTimeInterval(0.6), eligible: true))
    }
    func testVerticalStrokesAlsoWorkAndLongPausesReset() {
        var gesture = PettingGesture()
        for (index, y) in [0.0, 20, 0, 20].enumerated() {
            _ = gesture.sample(x: 0, y: y, at: now.addingTimeInterval(Double(index) * 0.15), eligible: true)
        }
        XCTAssertFalse(gesture.sample(x: 0, y: 0, at: now.addingTimeInterval(1.5), eligible: true))
        for (index, y) in [20.0, 0, 20].enumerated() {
            _ = gesture.sample(x: 0, y: y, at: now.addingTimeInterval(1.65 + Double(index) * 0.15), eligible: true)
        }
        XCTAssertTrue(gesture.sample(x: 0, y: 0, at: now.addingTimeInterval(2.1), eligible: true))
    }
}
