import XCTest
@testable import RoutineCore

final class RoutineTests: XCTestCase {
    var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/New_York")!
        return c
    }
    func date(_ text: String) -> Date { ISO8601DateFormatter().date(from: text)! }
    func reminder(hour: Int = 14, minute: Int = 0, days: Set<Int> = Set(1...7)) -> RoutineReminder {
        RoutineReminder(title: "Lunch", kind: .meal, hour: hour, minute: minute,
                        weekdays: days, updatedAt: date("2026-11-28T12:00:00Z"))
    }

    func testWeekdaysSkipWeekend() {
        let r = reminder(days: Set(2...6))
        XCTAssertEqual(r.nextDate(after: date("2026-11-28T12:00:00Z"), calendar: calendar), date("2026-11-30T19:00:00Z"))
    }

    func testDueTimeQueuesOnceAcrossRelaunch() throws {
        let r = reminder()
        var state = RoutineState(reminders: [r], now: date("2026-11-29T18:59:59Z"))
        state.evaluate(now: date("2026-11-29T19:00:00Z"), calendar: calendar)
        XCTAssertEqual(state.pending.count, 1)
        XCTAssertEqual(state.pending.first?.kind, .meal)
        state = try JSONDecoder().decode(RoutineState.self, from: JSONEncoder().encode(state))
        state.pending.removeAll()
        state.evaluate(now: date("2026-11-29T19:01:00Z"), calendar: calendar)
        XCTAssertTrue(state.pending.isEmpty)
        state.evaluate(now: date("2026-11-30T19:00:00Z"), calendar: calendar)
        XCTAssertEqual(state.pending.count, 1)
    }

    func testSnoozePreservesReminderAndDoesNotRepeat() {
        var state = RoutineState(reminders: [], now: date("2026-11-29T19:00:00Z"))
        let moment = ReminderMoment(title: "Lunch", kind: .meal, due: state.lastCheck)
        state.pending = [moment]
        state.snoozeFirst(now: state.lastCheck)
        XCTAssertTrue(state.pending.isEmpty)
        state.evaluate(now: date("2026-11-29T19:09:59Z"), calendar: calendar)
        XCTAssertTrue(state.pending.isEmpty)
        state.evaluate(now: date("2026-11-29T19:10:00Z"), calendar: calendar)
        XCTAssertEqual(state.pending.first?.id, moment.id)
        state.evaluate(now: date("2026-11-29T19:10:01Z"), calendar: calendar)
        XCTAssertEqual(state.pending.count, 1)
    }

    func testDisabledAndNewlyEditedRemindersDontFireRetroactively() {
        var r = reminder()
        r.updatedAt = date("2026-11-29T19:00:30Z")
        var state = RoutineState(reminders: [r], now: date("2026-11-29T18:00:00Z"))
        state.evaluate(now: date("2026-11-29T20:00:00Z"), calendar: calendar)
        XCTAssertTrue(state.pending.isEmpty)
        r.enabled = false; state.reminders = [r]
        state.evaluate(now: date("2026-11-30T20:00:00Z"), calendar: calendar)
        XCTAssertTrue(state.pending.isEmpty)
    }

    func testWakeCatchupIsBoundedAndMultipleEventsQueueInOrder() {
        var state = RoutineState(reminders: [reminder(hour: 21), reminder(hour: 14)], now: date("2026-11-20T12:00:00Z"))
        state.evaluate(now: date("2026-11-30T03:00:00Z"), calendar: calendar)
        XCTAssertEqual(state.pending.count, 2)
        XCTAssertEqual(state.pending.map(\.due), [date("2026-11-29T19:00:00Z"), date("2026-11-30T02:00:00Z")])
    }

    func testDSTSpringGapAndFallRepeatDeliverOnlyOnce() {
        var r = reminder(hour: 2, minute: 30)
        r.updatedAt = .distantPast
        XCTAssertEqual(r.nextDate(after: date("2026-03-08T05:00:00Z"), calendar: calendar), date("2026-03-08T07:00:00Z"))
        r.hour = 1
        var state = RoutineState(reminders: [r], now: date("2026-11-01T04:00:00Z"))
        state.evaluate(now: date("2026-11-01T05:30:00Z"), calendar: calendar)
        XCTAssertEqual(state.pending.count, 1)
        state.pending.removeAll()
        state.evaluate(now: date("2026-11-01T06:30:00Z"), calendar: calendar)
        XCTAssertTrue(state.pending.isEmpty)
    }

    func testDeleteRemovesPendingAndSnoozedMoments() {
        let r = reminder()
        var state = RoutineState(reminders: [r])
        let moment = ReminderMoment(reminderID: r.id, title: r.title, kind: r.kind, due: Date())
        state.pending = [moment]; state.snoozed = [moment]
        state.remove(r.id)
        XCTAssertTrue(state.reminders.isEmpty && state.pending.isEmpty && state.snoozed.isEmpty)
    }
}
