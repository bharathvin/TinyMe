import XCTest
@testable import RoutineCore

final class HoverSmileTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1000)
    func testHoverWithoutClickBecomesHappyAfterAShortDwell() {
        var hover = HoverSmile()
        XCTAssertFalse(hover.update(at: now, inside: true, eligible: true))
        XCTAssertTrue(hover.update(at: now.addingTimeInterval(0.17), inside: true, eligible: true))
        XCTAssertTrue(hover.update(at: now.addingTimeInterval(10), inside: true, eligible: true))
    }
    func testPassingOverOrLeavingDoesNotLatchTheSmile() {
        var hover = HoverSmile()
        _ = hover.update(at: now, inside: true, eligible: true)
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(0.1), inside: false, eligible: true))
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(1), inside: true, eligible: true))
        XCTAssertTrue(hover.update(at: now.addingTimeInterval(1.2), inside: true, eligible: true))
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(2), inside: false, eligible: true))
    }
    func testBlockedActivitiesClearTheHoverDwell() {
        var hover = HoverSmile()
        _ = hover.update(at: now, inside: true, eligible: true)
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(1), inside: true, eligible: false))
        XCTAssertFalse(hover.update(at: now.addingTimeInterval(2), inside: true, eligible: true))
    }
}
