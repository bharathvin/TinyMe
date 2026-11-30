import Foundation

/// No catch-up bursts: every stroll or playful moment earns a fresh quiet interval.
public struct IdleBehaviorSchedule {
    public enum Event: Equatable { case stroll, playful }
    public private(set) var nextStroll: Date
    public private(set) var nextPlayful: Date
    private var quietUntil: Date
    public init(now: Date) {
        nextStroll = now.addingTimeInterval(24)
        nextPlayful = now.addingTimeInterval(100)
        quietUntil = now
    }
    public mutating func rest(at now: Date, for seconds: TimeInterval) {
        quietUntil = max(quietUntil, now.addingTimeInterval(max(0, seconds)))
    }
    public mutating func next(at now: Date, strolling: Bool, playful: Bool,
                              strollDelay: TimeInterval, playfulDelay: TimeInterval) -> Event? {
        guard now >= quietUntil else { return nil }
        // A due stroll wins; do not stack a reaction immediately before or after walking.
        if strolling && now >= nextStroll {
            nextStroll = now.addingTimeInterval(max(45, strollDelay))
            quietUntil = now.addingTimeInterval(18)
            return .stroll
        }
        if playful && now >= nextPlayful {
            nextPlayful = now.addingTimeInterval(max(100, playfulDelay))
            quietUntil = now.addingTimeInterval(22)
            return .playful
        }
        return nil
    }
    public mutating func finishedStroll(at now: Date) {
        quietUntil = max(quietUntil, now.addingTimeInterval(18))
    }
}

/// Keep autonomous movement near the user's chosen spot, including at screen edges.
public enum RoamingArea {
    public static func bounds(anchor: Double, screen: ClosedRange<Double>, radius: Double = 200) -> ClosedRange<Double> {
        let anchor = min(screen.upperBound, max(screen.lowerBound, anchor))
        let radius = max(0, radius)
        return max(screen.lowerBound, anchor - radius)...min(screen.upperBound, anchor + radius)
    }
}
