import Foundation

/// Every release settles onto the display floor, including short lifts.
public struct DropPlan {
    public let startY: Double
    public let targetY: Double
    public let started: Date
    public let duration: Double
    public let isHigh: Bool
    public init(releaseY: Double, groundY: Double, screenHeight: Double, started: Date) {
        targetY = groundY
        startY = max(groundY, releaseY)
        self.started = started
        let height = startY - targetY
        duration = height <= 0.5 ? 0 : min(1.1, max(0.12, sqrt(2 * height / 1800)))
        // Half-screen releases are gentle; only the actual release height counts.
        isHigh = height > max(200, screenHeight * 0.55)
    }
    public func position(at date: Date) -> Double {
        guard duration > 0 else { return targetY }
        let t = min(1, max(0, date.timeIntervalSince(started) / duration))
        return startY + (targetY - startY) * t * t
    }
    public func isFinished(at date: Date) -> Bool { date.timeIntervalSince(started) >= duration }
    /// Sprite tiles have transparent padding below the feet. Name tags live above the character.
    public static func groundY(visibleMinY: Double, scale: Double) -> Double {
        visibleMinY - 20 * min(1.4, max(0.65, scale))
    }
}
