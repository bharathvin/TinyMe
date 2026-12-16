import Foundation

public enum ReminderKind: String, Codable, CaseIterable, Identifiable {
    case water, stretch, meal, exercise, read, work, sleep, goodbye, task
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .water: return "Drink water"
        case .stretch: return "Take a break"
        case .meal: return "Meal time"
        case .exercise: return "Move your body"
        case .read: return "Read a little"
        case .work: return "Start work"
        case .sleep: return "Wind down"
        case .goodbye: return "Finish work"
        case .task: return "Personal reminder"
        }
    }
    public var symbol: String {
        switch self {
        case .water: return "drop.fill"
        case .stretch: return "sun.max.fill"
        case .meal: return "fork.knife"
        case .exercise: return "dumbbell.fill"
        case .read: return "book.closed.fill"
        case .work: return "laptopcomputer"
        case .sleep: return "moon.stars.fill"
        case .goodbye: return "hand.wave.fill"
        case .task: return "heart.text.square.fill"
        }
    }
    public var activity: String { self == .work ? "focus" : (self == .goodbye ? "wave" : rawValue) }
}

public struct RoutineReminder: Codable, Identifiable, Equatable {
    public var id: UUID
    public var title: String
    public var kind: ReminderKind
    public var hour: Int
    public var minute: Int
    public var weekdays: Set<Int> // Calendar: Sunday = 1, Saturday = 7
    public var enabled: Bool
    public var updatedAt: Date

    public init(id: UUID = UUID(), title: String, kind: ReminderKind, hour: Int, minute: Int,
                weekdays: Set<Int> = Set(1...7), enabled: Bool = true, updatedAt: Date = Date()) {
        self.id = id; self.title = title; self.kind = kind
        self.hour = hour; self.minute = minute; self.weekdays = weekdays
        self.enabled = enabled; self.updatedAt = updatedAt
    }

    public func nextDate(after date: Date, calendar: Calendar = .current) -> Date? {
        guard enabled, (0...23).contains(hour), (0...59).contains(minute), !weekdays.isEmpty else { return nil }
        // Calendar handles local time, DST gaps, and repeated hours. Deliver once per local day.
        for offset in 0...7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: date)),
                  weekdays.contains(calendar.component(.weekday, from: day)),
                  let candidate = calendar.nextDate(after: day.addingTimeInterval(-1),
                    matching: DateComponents(hour: hour, minute: minute, second: 0),
                    matchingPolicy: .nextTime, repeatedTimePolicy: .first, direction: .forward),
                  calendar.isDate(candidate, inSameDayAs: day), candidate > date else { continue }
            return candidate
        }
        return nil
    }

    public static var samples: [RoutineReminder] {
        [(.work, 9, 0), (.water, 10, 30), (.meal, 12, 30), (.stretch, 14, 30),
         (.goodbye, 17, 0), (.read, 20, 0), (.sleep, 22, 30)].map { kind, hour, minute in
            RoutineReminder(title: kind.title, kind: kind, hour: hour, minute: minute, enabled: false)
        }
    }
}

public struct ReminderMoment: Codable, Identifiable, Equatable {
    public var id: UUID
    public var reminderID: UUID?
    public var title: String
    public var kind: ReminderKind
    public var due: Date
    public init(id: UUID = UUID(), reminderID: UUID? = nil, title: String, kind: ReminderKind, due: Date) {
        self.id = id; self.reminderID = reminderID; self.title = title; self.kind = kind; self.due = due
    }
}

public struct RoutineState: Codable, Equatable {
    public var reminders: [RoutineReminder]
    public var pending: [ReminderMoment] = []
    public var snoozed: [ReminderMoment] = []
    public var lastCheck: Date
    public var delivered: [UUID: Date] = [:]

    public init(reminders: [RoutineReminder] = RoutineReminder.samples, now: Date = Date()) {
        self.reminders = reminders; lastCheck = now
    }

    public mutating func evaluate(now: Date, calendar: Calendar = .current) {
        // Catch up only the latest day; never flood the companion with a week of old events.
        let since = max(lastCheck, now.addingTimeInterval(-24 * 60 * 60))
        for reminder in reminders where reminder.enabled {
            let lower = max(since, reminder.updatedAt, delivered[reminder.id] ?? .distantPast)
            if let due = reminder.nextDate(after: lower, calendar: calendar), due <= now {
                pending.append(ReminderMoment(reminderID: reminder.id, title: reminder.title, kind: reminder.kind, due: due))
                delivered[reminder.id] = due
            }
        }
        pending.append(contentsOf: snoozed.filter { $0.due <= now })
        snoozed.removeAll { $0.due <= now }
        pending.sort { $0.due < $1.due }
        lastCheck = now
    }

    public mutating func snoozeFirst(now: Date, minutes: Double = 10) {
        guard let first = pending.first else { return }
        snooze(first.id, now: now, minutes: minutes)
    }

    /// A clock change should never surface a future alert. Keep older items in the inbox.
    public func isCurrent(_ moment: ReminderMoment) -> Bool {
        (0..<3600).contains(lastCheck.timeIntervalSince(moment.due))
    }

    public var onDesktop: ReminderMoment? { pending.last(where: isCurrent) }

    /// Scheduled items have minute precision, but snoozes and expiry can fall between minutes.
    public func needsEvaluation(at now: Date) -> Bool {
        if now < lastCheck || floor(now.timeIntervalSinceReferenceDate / 60) != floor(lastCheck.timeIntervalSinceReferenceDate / 60) { return true }
        if snoozed.contains(where: { $0.due <= now }) { return true }
        return pending.contains {
            ($0.due > lastCheck && $0.due <= now) || (isCurrent($0) && now.timeIntervalSince($0.due) >= 3600)
        }
    }

    public mutating func snooze(_ id: UUID, now: Date, minutes: Double) {
        guard let index = pending.firstIndex(where: { $0.id == id }) else { return }
        var moment = pending.remove(at: index)
        moment.due = now.addingTimeInterval(minutes * 60)
        snoozed.append(moment)
    }

    public func upcoming(after date: Date, waterDue: Date? = nil, calendar: Calendar = .current) -> (title: String, kind: ReminderKind, due: Date)? {
        var options = snoozed.filter { $0.due > date }.map { ($0.title, $0.kind, $0.due) }
        if let waterDue, waterDue > date { options.append(("Drink water", .water, waterDue)) }
        for item in reminders {
            if let due = item.nextDate(after: date, calendar: calendar) { options.append((item.title, item.kind, due)) }
        }
        return options.min { $0.2 < $1.2 }
    }

    public mutating func remove(_ id: UUID) {
        reminders.removeAll { $0.id == id }
        pending.removeAll { $0.reminderID == id }
        snoozed.removeAll { $0.reminderID == id }
        delivered.removeValue(forKey: id)
    }
}
