import XCTest
@testable import RoutineCore

final class HoverSmileTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1000)
    func testHoverWithoutClickWaitsOneFullSecondThenStaysActive() {
        var hover = HoverSmile()
        XCTAssertFalse(hover.update(at: now, inside: true, eligible: true))
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(0.999), inside: true, eligible: true))
        XCTAssertFalse(hover.shouldPlaySound)
        XCTAssertTrue(hover.update(at: now.addingTimeInterval(1), inside: true, eligible: true))
        XCTAssertTrue(hover.update(at: now.addingTimeInterval(10), inside: true, eligible: true))
    }
    func testPassingOverOrLeavingDoesNotLatchTheSmile() {
        var hover = HoverSmile()
        _ = hover.update(at: now, inside: true, eligible: true)
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(0.1), inside: false, eligible: true))
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(1), inside: true, eligible: true))
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(1.9), inside: true, eligible: true))
        XCTAssertTrue(hover.update(at: now.addingTimeInterval(2), inside: true, eligible: true))
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(3), inside: false, eligible: true))
    }
    func testBlockedActivitiesClearTheHoverDwell() {
        var hover = HoverSmile()
        _ = hover.update(at: now, inside: true, eligible: true)
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(1), inside: true, eligible: false))
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(2), inside: true, eligible: true))
    }
    func testGiggleCuesRepeatGentlyOnlyDuringConfirmedHover() {
        var hover = HoverSmile()
        _ = hover.update(at: now, inside: true, eligible: true)
        _ = hover.update(at: now.addingTimeInterval(1), inside: true, eligible: true)
        XCTAssertTrue(hover.shouldPlaySound)
        XCTAssertTrue(hover.update(at: now.addingTimeInterval(3.3), inside: true, eligible: true))
        XCTAssertFalse(hover.shouldPlaySound)
        XCTAssertTrue(hover.update(at: now.addingTimeInterval(3.5), inside: true, eligible: true))
        XCTAssertTrue(hover.shouldPlaySound)
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(4), inside: false, eligible: true))
        XCTAssertFalse(hover.shouldPlaySound)
    }
    func testReturningAfterAnActiveGiggleNeedsAnotherFullDwell() {
        var hover = HoverSmile()
        _ = hover.update(at: now, inside: true, eligible: true)
        XCTAssertTrue(hover.update(at: now.addingTimeInterval(1), inside: true, eligible: true))
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(2), inside: false, eligible: true))
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(3), inside: true, eligible: true))
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(3.9), inside: true, eligible: true))
        XCTAssertTrue(hover.update(at: now.addingTimeInterval(4), inside: true, eligible: true))
        XCTAssertTrue(hover.shouldPlaySound)
    }
}
