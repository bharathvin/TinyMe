import Foundation

/// A lifted companion returns to its previous shelf; ordinary repositioning stays put.
public struct DropPlan {
    public let startY: Double
    public let targetY: Double
    public let started: Date
    public let duration: Double
    public let isHigh: Bool
    public init(releaseY: Double, restingY: Double, peakY: Double, started: Date) {
        startY = releaseY
        targetY = releaseY - restingY >= 80 ? restingY : releaseY
        self.started = started
        duration = targetY == startY ? 0 : min(0.85, max(0.25, sqrt(2 * (startY - targetY) / 1600)))
        isHigh = peakY - min(releaseY, restingY) >= 180
    }
    public func position(at date: Date) -> Double {
        guard duration > 0 else { return targetY }
        let t = min(1, max(0, date.timeIntervalSince(started) / duration))
        return startY + (targetY - startY) * t * t
    }
    public func isFinished(at date: Date) -> Bool { date.timeIntervalSince(started) >= duration }
}
