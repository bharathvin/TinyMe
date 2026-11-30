import Foundation

/// A brief silent dwell recognises hovering without requiring a click or cursor rubbing.
public struct HoverSmile {
    private var entered: Date?
    public init() {}
    public mutating func update(at now: Date, inside: Bool, eligible: Bool) -> Bool {
        guard inside && eligible else { entered = nil; return false }
        if entered == nil { entered = now }
        return now.timeIntervalSince(entered ?? now) >= 0.16
    }
}
