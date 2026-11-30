import Foundation

/// Recognizes intentional back-and-forth strokes, not hovering or a single cursor pass.
public struct PettingGesture {
    private var previous: (x: Double, y: Double, time: Date)?
    private var started: Date?
    private var direction: (x: Double, y: Double)?
    private var travel = 0.0
    private var reversals = 0
    private var cooldownUntil = Date.distantPast
    public init() {}
    public mutating func reset() {
        previous = nil; started = nil; direction = nil; travel = 0; reversals = 0
    }
    public mutating func sample(x: Double, y: Double, at now: Date, eligible: Bool) -> Bool {
        guard eligible, now >= cooldownUntil else { reset(); return false }
        guard let last = previous else { previous = (x, y, now); started = now; return false }
        if now.timeIntervalSince(last.time) > 0.35 || now.timeIntervalSince(started ?? now) > 2.5 {
            reset(); previous = (x, y, now); started = now; return false
        }
        let dx = x - last.x, dy = y - last.y
        let distance = hypot(dx, dy)
        guard distance >= 7 else { return false }
        // A cursor jump across the screen is not a pat.
        guard distance <= 90 else { reset(); previous = (x, y, now); started = now; return false }
        let unit = (x: dx / distance, y: dy / distance)
        if let direction, direction.x * unit.x + direction.y * unit.y < -0.4 { reversals += 1 }
        direction = unit; travel += distance; previous = (x, y, now)
        if reversals >= 3, travel >= 65, now.timeIntervalSince(started ?? now) >= 0.4 {
            cooldownUntil = now.addingTimeInterval(8); reset(); return true
        }
        return false
    }
}
