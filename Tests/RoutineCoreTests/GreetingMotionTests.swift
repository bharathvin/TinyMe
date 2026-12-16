import XCTest
@testable import RoutineCore

final class GreetingMotionTests: XCTestCase {
    func testLiftDoubleWaveAndLanding() {
        let samples = [0.05, 0.17, 0.37, 0.52, 0.74, 0.91, 1.12, 1.30, 1.5, 1.8]
        let poses = samples.map { GreetingMotion(elapsed: $0) }
        XCTAssertEqual(poses.map(\.frame), [0, 1, 2, 3, 2, 3, 2, 3, 4, 5])
        XCTAssertEqual(poses.first?.lift, 0)
        XCTAssertGreaterThan(poses[2].lift, 15)
        XCTAssertGreaterThan(poses[6].lift, 0)
        XCTAssertLessThan(poses[6].lift, poses[2].lift)
        XCTAssertEqual(poses.last?.lift, 0)
        XCTAssertEqual(poses.last?.tilt, 0)
        XCTAssertTrue(GreetingMotion(elapsed: GreetingMotion.duration).resting)
        XCTAssertEqual(GreetingMotion(elapsed: GreetingMotion.cycle), GreetingMotion(elapsed: 0))
    }

    func testReducedMotionHoldsASmilingRaisedHand() {
        let pose = GreetingMotion(elapsed: 0, still: true)
        XCTAssertEqual(pose.frame, 2)
        XCTAssertEqual(pose.lift, 0)
        XCTAssertEqual(pose.tilt, 0)
        XCTAssertEqual(pose, GreetingMotion(elapsed: 77, still: true))
    }

    func testAlwaysWithinSpriteAndWindowBounds() {
        for tick in -1...500 {
            let pose = GreetingMotion(elapsed: Double(tick) / 100)
            XCTAssertTrue((0...5).contains(pose.frame))
            XCTAssertTrue((0...16).contains(pose.lift))
            XCTAssertTrue((0...1).contains(pose.sparkle))
            if pose.resting {
                XCTAssertEqual(pose.lift, 0)
                XCTAssertEqual(pose.sparkle, 0)
                XCTAssertEqual(pose.tilt, 0)
            }
        }
    }
}
