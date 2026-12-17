import XCTest
@testable import RoutineCore

final class SleepPreferencesTests: XCTestCase {
    func testSleepSoundsMigrateAndCanBeDisabledWithoutLosingCustomWords() throws {
        var preferences = try JSONDecoder().decode(CompanionPreferences.self, from: Data("{}".utf8))
        XCTAssertTrue(preferences.sleepSounds)
        preferences.sleepSounds = false; preferences.pickup = "Hold tight!"
        let restored = try JSONDecoder().decode(CompanionPreferences.self, from: JSONEncoder().encode(preferences))
        XCTAssertFalse(restored.sleepSounds); XCTAssertEqual(restored.pickup, "Hold tight!")
        let legacy = try JSONDecoder().decode(CompanionPreferences.self, from: Data(#"{"pickup":"Whee! ✨"}"#.utf8))
        XCTAssertEqual(legacy.pickup, "Up we go!")
        for phrase in ["Eep! ✧", "Whoa… feet off the floor! ✧", "", "My own message"] {
            let data = try JSONEncoder().encode(["pickup": phrase])
            let loaded = try JSONDecoder().decode(CompanionPreferences.self, from: data)
            XCTAssertEqual(loaded.pickup, phrase.isEmpty || phrase == "My own message" ? phrase : "Up we go!")
        }
    }
}
