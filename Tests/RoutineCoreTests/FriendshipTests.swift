import XCTest
@testable import RoutineCore

final class FriendshipTests: XCTestCase {
    func testSoloIsDefaultAndFriendshipChoicePersists() throws {
        var preferences = try JSONDecoder().decode(CompanionPreferences.self, from: Data("{}".utf8))
        XCTAssertFalse(preferences.friendship)
        preferences.friendship = true; preferences.friendPet = "cat"; preferences.sharedPlay = false
        let restored = try JSONDecoder().decode(CompanionPreferences.self, from: JSONEncoder().encode(preferences))
        XCTAssertTrue(restored.friendship); XCTAssertEqual(restored.friendPet, "cat"); XCTAssertFalse(restored.sharedPlay)
        preferences.friendPet = "invalid"; preferences.normalize(); XCTAssertEqual(preferences.friendPet, "dog")
    }
    func testGreetingsNeverComeFromIdleLaunchOrReminders() {
        for source in [GreetingTrigger.launch, .idle, .reminder] {
            XCTAssertFalse(GreetingPolicy.allows(source, enabled: true, quiet: false, focusMuted: false))
        }
        XCTAssertTrue(GreetingPolicy.allows(.click, enabled: true, quiet: false, focusMuted: false))
        XCTAssertFalse(GreetingPolicy.allows(.click, enabled: false, quiet: false, focusMuted: false))
        XCTAssertFalse(GreetingPolicy.allows(.click, enabled: true, quiet: true, focusMuted: false))
        XCTAssertFalse(GreetingPolicy.allows(.click, enabled: true, quiet: false, focusMuted: true))
        XCTAssertTrue(GreetingPolicy.allows(.preview, enabled: false, quiet: false, focusMuted: false))
    }
    func testFetchCompletesAndReturnsBesidePerson() {
        var game = FetchGame(ownerX: 200, petX: 330, bounds: 88...1012, floor: 75, ceiling: 800)
        game.toss(x: 245, y: 100, velocityX: 470, velocityY: 510)
        var sawChase = false, sawReturn = false, sawCelebrate = false
        for _ in 0..<1500 {
            game.step(seconds: 1.0 / 30, ownerX: 200)
            sawChase = sawChase || game.phase == .chasing
            sawReturn = sawReturn || game.phase == .returning
            sawCelebrate = sawCelebrate || game.phase == .celebrating
            XCTAssertTrue(game.bounds.contains(game.ballX)); XCTAssertTrue(game.bounds.contains(game.petX))
            XCTAssertGreaterThanOrEqual(game.ballY, game.floor); XCTAssertLessThanOrEqual(game.ballY, game.ceiling)
        }
        XCTAssertTrue(sawChase); XCTAssertTrue(sawReturn); XCTAssertTrue(sawCelebrate)
        XCTAssertEqual(game.phase, .resting); XCTAssertEqual(game.petX, 325, accuracy: 3)
    }
    func testFastThrowsStayInsideNegativeDisplayCoordinates() {
        var game = FetchGame(ownerX: -300, petX: -430, bounds: -1100 ... -88, floor: -780, ceiling: -30)
        game.toss(x: -100, y: -40, velocityX: 9999, velocityY: 9999)
        for _ in 0..<1500 {
            game.step(seconds: 1.0 / 30, ownerX: -300)
            XCTAssertTrue(game.bounds.contains(game.ballX)); XCTAssertTrue(game.bounds.contains(game.petX))
            XCTAssertGreaterThanOrEqual(game.ballY, -780); XCTAssertLessThanOrEqual(game.ballY, -30)
        }
        XCTAssertEqual(game.phase, .resting)
    }
    func testCancellationAndNewTossDoNotKeepAnOldReturn() {
        var game = FetchGame(ownerX: 200, petX: 330, bounds: 88...1012, floor: 75)
        game.toss(x: 500, y: 400, velocityX: 300, velocityY: -100)
        game.step(seconds: 0.03, ownerX: 200); game.cancel()
        XCTAssertEqual(game.phase, .resting); XCTAssertEqual(game.ballY, 75)
        game.toss(x: 100, y: 75, velocityX: -200, velocityY: 300)
        XCTAssertEqual(game.phase, .flying)
        for _ in 0..<1500 { game.step(seconds: 1.0 / 30, ownerX: 900) }
        XCTAssertEqual(game.phase, .resting); XCTAssertEqual(game.petX, 775, accuracy: 3)
    }
}
