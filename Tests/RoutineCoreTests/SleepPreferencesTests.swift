import XCTest
@testable import RoutineCore

final class SleepPreferencesTests: XCTestCase {
    func testSleepSoundsMigrateAndCanBeDisabledWithoutLosingCustomWords() throws {
        var preferences = try JSONDecoder().decode(CompanionPreferences.self, from: Data("{}".utf8))
        XCTAssertTrue(preferences.sleepSounds)
        preferences.sleepSounds = false; preferences.pickup = "Up we go!"
        let restored = try JSONDecoder().decode(CompanionPreferences.self, from: JSONEncoder().encode(preferences))
        XCTAssertFalse(restored.sleepSounds); XCTAssertEqual(restored.pickup, "Up we go!")
        let legacy = try JSONDecoder().decode(CompanionPreferences.self, from: Data(#"{"pickup":"Whee! ✨"}"#.utf8))
        XCTAssertEqual(legacy.pickup, "Eep! ✧")
    }
}
