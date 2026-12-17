import XCTest
@testable import RoutineCore

final class HoverSmileTests: XCTestCase {
    private var hover = HoverSmile()
    private func move(_ seconds: Double, _ x: Double, y: Double = 25, inside: Bool = true,
                      eligible: Bool = true, pats: Bool = true) -> Bool {
        hover.update(at: Date(timeIntervalSince1970: 1000 + seconds), pointer: CGPoint(x: x, y: y),
                     inside: inside, eligible: eligible, pats: pats)
    }

    func testStationaryPointerNeverReactsEvenIfPanelMovesUnderIt() {
        XCTAssertFalse(move(0, 10, inside: false))
        XCTAssertFalse(move(1, 10))
        XCTAssertFalse(move(2, 10))
        XCTAssertFalse(move(20, 10))
        XCTAssertFalse(hover.shouldPlaySound)
        XCTAssertTrue(move(20.1, 10, y: 27))
        XCTAssertTrue(hover.shouldPlaySound)
    }

    func testOneSecondDelayStillAppliesToFastStrokes() {
        for i in 0...9 {
            XCTAssertFalse(move(Double(i) / 10, i.isMultiple(of: 2) ? 10 : 35))
            XCTAssertFalse(hover.isPatted)
            XCTAssertFalse(hover.shouldPlaySound)
        }
        XCTAssertFalse(move(0.999, 20))
        XCTAssertTrue(move(1, 23))
        XCTAssertTrue(hover.shouldPlaySound)
    }

    func testStoppingJustBeforeDwellDoesNotPlayALateLaugh() {
        XCTAssertFalse(move(0, 5))
        XCTAssertFalse(move(0.98, 10))
        XCTAssertFalse(move(1.01, 10))
        XCTAssertFalse(hover.shouldPlaySound)
        XCTAssertTrue(move(1.03, 12))
    }

    func testStoppingAndResumingInsideDoesNotRetriggerRapidAudio() {
        XCTAssertFalse(move(0, 10))
        XCTAssertTrue(move(1, 12))
        XCTAssertTrue(move(1.05, 12))
        XCTAssertFalse(move(1.14, 12))
        XCTAssertFalse(hover.shouldPlaySound)
        XCTAssertTrue(move(1.2, 15))
        XCTAssertFalse(hover.shouldPlaySound)
        XCTAssertFalse(move(1.5, 15))
        XCTAssertTrue(move(2, 19))
        XCTAssertTrue(hover.shouldPlaySound)
    }

    func testExitAndBlockedActivityStopImmediatelyAndResetDwell() {
        for blocked in [false, true] {
            hover = HoverSmile()
            XCTAssertFalse(move(0, 1))
            XCTAssertTrue(move(1, 20))
            XCTAssertFalse(move(1.01, 21, inside: blocked, eligible: !blocked))
            XCTAssertFalse(hover.shouldPlaySound)
            XCTAssertFalse(move(1.03, 22))
            XCTAssertFalse(move(2, 23))
            XCTAssertTrue(move(2.05, 24))
        }
    }

    func testPatsNeverOutliveMotionOrBypassSetting() {
        for enabled in [true, false] {
            hover = HoverSmile()
            XCTAssertFalse(move(0, 15))
            for n in 0...4 {
                XCTAssertTrue(move(1 + Double(n) * 0.125, n.isMultiple(of: 2) ? 10 : 35, pats: enabled))
            }
            XCTAssertEqual(hover.isPatted, enabled)
            XCTAssertFalse(move(1.66, 10))
            XCTAssertFalse(hover.isPatted)
        }
    }

    func testCardClockExpiresWithoutAnotherPointerEvent() {
        XCTAssertFalse(move(0, 10))
        XCTAssertTrue(move(1, 20))
        XCTAssertTrue(hover.isActive(at: Date(timeIntervalSince1970: 1001.05)))
        XCTAssertFalse(hover.isActive(at: Date(timeIntervalSince1970: 1001.14)))
    }

    func testSoundRepeatsOnlyDuringMotion() {
        XCTAssertFalse(move(0, 0))
        XCTAssertTrue(move(1, 4))
        XCTAssertTrue(hover.shouldPlaySound)
        XCTAssertTrue(move(3.33, 11))
        XCTAssertFalse(hover.shouldPlaySound)
        XCTAssertTrue(move(3.44, 13))
        XCTAssertTrue(hover.shouldPlaySound)
        XCTAssertFalse(move(6, 13))
        XCTAssertFalse(hover.shouldPlaySound)
    }
}
