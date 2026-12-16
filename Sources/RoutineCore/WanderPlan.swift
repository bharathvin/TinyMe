import Foundation

/// A bounded stroll driven by absolute time, so timer jitter cannot change speed.
public struct WanderPlan {
    public let startX: Double
    public let targetX: Double
    public let started: Date
    public let duration: TimeInterval
    public init(startX: Double, targetX: Double, bounds: ClosedRange<Double>, started: Date, speed: Double = 30) {
        self.startX = min(bounds.upperBound, max(bounds.lowerBound, startX))
        self.targetX = min(bounds.upperBound, max(bounds.lowerBound, targetX))
        self.started = started
        duration = max(0.1, abs(self.targetX - self.startX) / max(1, speed))
    }
    public func position(at date: Date) -> Double {
        let t = min(1, max(0, date.timeIntervalSince(started) / duration))
        return startX + (targetX - startX) * t * t * (3 - 2 * t)
    }
    /// Drive the foot cycle from travel, including the ease-in and ease-out.
    public func stridePhase(at date: Date, scale: Double) -> Double {
        let stride = 40 * min(1.4, max(0.65, scale))
        return (abs(position(at: date) - startX) / stride).truncatingRemainder(dividingBy: 1)
    }
    public func isFinished(at date: Date) -> Bool { date.timeIntervalSince(started) >= duration }
}
