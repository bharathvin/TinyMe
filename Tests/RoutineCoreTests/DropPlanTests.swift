import XCTest
@testable import RoutineCore

final class DropPlanTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1000)
    func testHighLiftFallsToPreviousShelfWithoutOvershooting() {
        let plan = DropPlan(releaseY: 410, restingY: 100, peakY: 430, started: now)
        XCTAssertTrue(plan.isHigh)
        XCTAssertEqual(plan.position(at: now), 410)
        XCTAssertEqual(plan.position(at: now.addingTimeInterval(plan.duration / 2)), 332.5, accuracy: 0.001)
        XCTAssertEqual(plan.position(at: now.addingTimeInterval(10)), 100)
        XCTAssertTrue(plan.isFinished(at: now.addingTimeInterval(1)))
    }
    func testOrdinaryRepositioningDoesNotMoveOnRelease() {
        for y in [50.0, 100, 155] {
            let plan = DropPlan(releaseY: y, restingY: 100, peakY: max(100, y), started: now)
            XCTAssertEqual(plan.duration, 0)
            XCTAssertEqual(plan.position(at: now), y)
            XCTAssertFalse(plan.isHigh)
        }
    }
    func testLiftAndLowerStillRecognizesTheHighDrop() {
        let plan = DropPlan(releaseY: -400, restingY: -400, peakY: -100, started: now)
        XCTAssertTrue(plan.isHigh)
        XCTAssertEqual(plan.targetY, -400)
        XCTAssertEqual(plan.duration, 0)
    }
    func testNewSoundPreferencesMigrateAndPersist() throws {
        var preferences = try JSONDecoder().decode(CompanionPreferences.self, from: Data("{}".utf8))
        XCTAssertTrue(preferences.interactionSounds)
        XCTAssertTrue(preferences.dropReactions)
        preferences.interactionSounds = false; preferences.dropReactions = false
        let restored = try JSONDecoder().decode(CompanionPreferences.self, from: JSONEncoder().encode(preferences))
        XCTAssertFalse(restored.interactionSounds); XCTAssertFalse(restored.dropReactions)
    }
}
