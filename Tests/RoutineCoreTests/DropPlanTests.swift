import XCTest
@testable import RoutineCore

final class DropPlanTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1000)
    func testHighLiftFallsToFloorWithoutOvershooting() {
        let plan = DropPlan(releaseY: 510, groundY: 100, screenHeight: 600, started: now)
        XCTAssertTrue(plan.isHigh)
        XCTAssertEqual(plan.position(at: now), 510)
        XCTAssertEqual(plan.position(at: now.addingTimeInterval(plan.duration / 2)), 407.5, accuracy: 0.001)
        XCTAssertEqual(plan.position(at: now.addingTimeInterval(10)), 100)
        XCTAssertTrue(plan.isFinished(at: now.addingTimeInterval(1.1)))
    }
    func testEvenShortLiftsReturnToFloor() {
        for y in [101.0, 125, 155] {
            let plan = DropPlan(releaseY: y, groundY: 100, screenHeight: 600, started: now)
            XCTAssertGreaterThan(plan.duration, 0)
            XCTAssertEqual(plan.targetY, 100)
            XCTAssertFalse(plan.isHigh)
        }
    }
    func testFloorAndBelowFloorReleasesNeverFallUnderneath() {
        for y in [50.0, 100] {
            let plan = DropPlan(releaseY: y, groundY: 100, screenHeight: 600, started: now)
            XCTAssertEqual(plan.position(at: now), 100)
            XCTAssertEqual(plan.duration, 0)
        }
    }
    func testLoweringBeforeReleaseDoesNotCry() {
        let plan = DropPlan(releaseY: -400, groundY: -400, screenHeight: 800, started: now)
        XCTAssertFalse(plan.isHigh)
        XCTAssertEqual(plan.targetY, -400)
        XCTAssertEqual(plan.duration, 0)
    }
    func testHalfScreenReleasesStayGentleOnDifferentDisplays() {
        for height in [600.0, 800, 1200] {
            let plan = DropPlan(releaseY: -800 + height / 2, groundY: -800, screenHeight: height, started: now)
            XCTAssertFalse(plan.isHigh)
            let high = DropPlan(releaseY: -800 + height * 0.7, groundY: -800, screenHeight: height, started: now)
            XCTAssertTrue(high.isHigh)
        }
    }
    func testCryingStartsStrictlyAboveTheHigherThreshold() {
        XCTAssertFalse(DropPlan(releaseY: 440, groundY: 0, screenHeight: 800, started: now).isHigh)
        XCTAssertTrue(DropPlan(releaseY: 441, groundY: 0, screenHeight: 800, started: now).isHigh)
    }
    func testFloorUsesDisplayCoordinatesAndSpriteScale() {
        XCTAssertEqual(DropPlan.groundY(visibleMinY: 80, scale: 1), 60)
        XCTAssertEqual(DropPlan.groundY(visibleMinY: -900, scale: 1.4), -928)
    }
    func testNewSoundPreferencesMigrateAndPersist() throws {
        var preferences = try JSONDecoder().decode(CompanionPreferences.self, from: Data("{}".utf8))
        XCTAssertTrue(preferences.interactionSounds)
        XCTAssertTrue(preferences.dropReactions)
        XCTAssertTrue(preferences.petting)
        preferences.interactionSounds = false; preferences.dropReactions = false; preferences.petting = false
        let restored = try JSONDecoder().decode(CompanionPreferences.self, from: JSONEncoder().encode(preferences))
        XCTAssertFalse(restored.interactionSounds); XCTAssertFalse(restored.dropReactions); XCTAssertFalse(restored.petting)
    }
}
