import XCTest
@testable import RoutineCore

final class PreferencesTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(secondsFromGMT: 0)!; return c
    }
    private func date(_ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: hour, minute: minute))!
    }
    func testQuietHoursCrossMidnightWithExactBoundaries() {
        var p = CompanionPreferences(); p.quietHours = true
        XCTAssertTrue(p.isQuiet(at: date(22), calendar: calendar))
        XCTAssertTrue(p.isQuiet(at: date(0, 30), calendar: calendar))
        XCTAssertTrue(p.isQuiet(at: date(7, 59), calendar: calendar))
        XCTAssertFalse(p.isQuiet(at: date(8), calendar: calendar))
        XCTAssertFalse(p.isQuiet(at: date(21, 59), calendar: calendar))
        p.quietStart = 10 * 60; p.quietEnd = 12 * 60
        XCTAssertTrue(p.isQuiet(at: date(11), calendar: calendar))
        XCTAssertFalse(p.isQuiet(at: date(23), calendar: calendar))
        p.quietEnd = p.quietStart
        XCTAssertFalse(p.isQuiet(at: date(11), calendar: calendar))
    }
    func testOlderSettingsGainDefaultsAndBadValuesAreClamped() throws {
        let json = Data("{\"wandering\":false,\"characterScale\":99,\"opacity\":-2,\"volume\":5,\"snoozeMinutes\":0,\"accent\":\"old-theme\"}".utf8)
        let p = try JSONDecoder().decode(CompanionPreferences.self, from: json)
        XCTAssertFalse(p.wandering); XCTAssertEqual(p.characterScale, 1.4)
        XCTAssertEqual(p.opacity, 0.4); XCTAssertEqual(p.volume, 1)
        XCTAssertEqual(p.snoozeMinutes, 10); XCTAssertEqual(p.accent, .lavender)
        XCTAssertEqual(p.nickname, "TinyMe")
        XCTAssertEqual(try JSONDecoder().decode(CompanionPreferences.self, from: JSONEncoder().encode(p)), p)
    }
}
