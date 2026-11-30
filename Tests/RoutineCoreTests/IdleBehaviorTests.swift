import XCTest
@testable import RoutineCore

final class IdleBehaviorTests: XCTestCase {
    let start = Date(timeIntervalSince1970: 1000)
    func testQuietStartupAndStrollCooldown() {
        var schedule = IdleBehaviorSchedule(now: start)
        XCTAssertNil(schedule.next(at: start.addingTimeInterval(20), strolling: true, playful: true, strollDelay: 60, playfulDelay: 120))
        XCTAssertEqual(schedule.next(at: start.addingTimeInterval(24), strolling: true, playful: true, strollDelay: 60, playfulDelay: 120), .stroll)
        XCTAssertNil(schedule.next(at: start.addingTimeInterval(30), strolling: true, playful: true, strollDelay: 60, playfulDelay: 120))
        schedule.finishedStroll(at: start.addingTimeInterval(35))
        XCTAssertNil(schedule.next(at: start.addingTimeInterval(40), strolling: true, playful: true, strollDelay: 60, playfulDelay: 120))
        XCTAssertEqual(schedule.next(at: start.addingTimeInterval(84), strolling: true, playful: false, strollDelay: 60, playfulDelay: 120), .stroll)
    }
    func testNearbyPointerAndInteractionsDelayOverdueEvents() {
        var schedule = IdleBehaviorSchedule(now: start)
        let now = start.addingTimeInterval(300)
        schedule.rest(at: now, for: 20)
        XCTAssertNil(schedule.next(at: now.addingTimeInterval(19), strolling: true, playful: true, strollDelay: 60, playfulDelay: 120))
        XCTAssertEqual(schedule.next(at: now.addingTimeInterval(20), strolling: true, playful: true, strollDelay: 60, playfulDelay: 120), .stroll)
        XCTAssertNil(schedule.next(at: now.addingTimeInterval(21), strolling: true, playful: true, strollDelay: 60, playfulDelay: 120))
    }
    func testStationaryPlayAndDisabledBehavior() {
        var schedule = IdleBehaviorSchedule(now: start)
        let now = start.addingTimeInterval(110)
        XCTAssertNil(schedule.next(at: now, strolling: false, playful: false, strollDelay: 60, playfulDelay: 120))
        XCTAssertEqual(schedule.next(at: now, strolling: false, playful: true, strollDelay: 60, playfulDelay: 120), .playful)
        XCTAssertNil(schedule.next(at: now.addingTimeInterval(30), strolling: false, playful: true, strollDelay: 60, playfulDelay: 120))
        XCTAssertEqual(schedule.next(at: now.addingTimeInterval(120), strolling: false, playful: true, strollDelay: 60, playfulDelay: 120), .playful)
    }
    func testWakeDoesNotReplayMissedEventsInABurst() {
        var schedule = IdleBehaviorSchedule(now: start)
        let wake = start.addingTimeInterval(8 * 3600)
        schedule.rest(at: wake, for: 30)
        XCTAssertNil(schedule.next(at: wake.addingTimeInterval(29), strolling: true, playful: true, strollDelay: 60, playfulDelay: 120))
        XCTAssertEqual(schedule.next(at: wake.addingTimeInterval(30), strolling: true, playful: true, strollDelay: 60, playfulDelay: 120), .stroll)
        XCTAssertNil(schedule.next(at: wake.addingTimeInterval(31), strolling: true, playful: true, strollDelay: 60, playfulDelay: 120))
        XCTAssertEqual(schedule.nextStroll, wake.addingTimeInterval(90))
    }
    func testRoamingPatchStaysNearUserPlacementAndWithinMonitor() {
        XCTAssertEqual(RoamingArea.bounds(anchor: 600, screen: 0...1100), 400...800)
        XCTAssertEqual(RoamingArea.bounds(anchor: 1090, screen: 0...1100), 890...1100)
        XCTAssertEqual(RoamingArea.bounds(anchor: -900, screen: -1280 ... -340), -1100 ... -700)
        XCTAssertEqual(RoamingArea.bounds(anchor: 500, screen: 0...0), 0...0)
    }
    func testOldPreferencesGainSurprisesAndSavedChoicePersists() throws {
        var preferences = try JSONDecoder().decode(CompanionPreferences.self, from: Data("{\"wandering\":true}".utf8))
        XCTAssertTrue(preferences.playfulMoments)
        preferences.playfulMoments = false
        let restored = try JSONDecoder().decode(CompanionPreferences.self, from: JSONEncoder().encode(preferences))
        XCTAssertFalse(restored.playfulMoments)
    }
    func testLongWalksUseTheDisplayWhileShortWalksStayNearHome() {
        XCTAssertEqual(RoamingArea.bounds(anchor: 600, screen: 0...1100, length: .long), 0...1100)
        XCTAssertEqual(RoamingArea.bounds(anchor: 600, screen: 0...1100, length: .short), 400...800)
    }
    func testLongTargetChoosesRoomInsteadOfTinyTripsAtEdges() {
        XCTAssertEqual(RoamingArea.target(from: 1050, bounds: 0...1100, distance: 500, preferRight: true), 550)
        XCTAssertEqual(RoamingArea.target(from: 30, bounds: 0...1100, distance: 500, preferRight: false), 530)
        XCTAssertEqual(RoamingArea.target(from: -1000, bounds: -1280 ... -340, distance: 500, preferRight: true), -500)
        XCTAssertEqual(RoamingArea.target(from: 0, bounds: 0...0, distance: 500, preferRight: true), 0)
    }
    func testLongWalkIsTheDefaultAndShortChoicePersists() throws {
        var preferences = try JSONDecoder().decode(CompanionPreferences.self, from: Data("{}".utf8))
        XCTAssertEqual(preferences.walkLength, .long)
        preferences.walkLength = .short
        XCTAssertEqual(try JSONDecoder().decode(CompanionPreferences.self, from: JSONEncoder().encode(preferences)).walkLength, .short)
    }
}
