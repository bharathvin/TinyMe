import Foundation

/// One uninterrupted second confirms affection; visual playback lasts until exit.
public struct HoverSmile {
    private var entered: Date?
    private var lastGiggle: Date?
    public private(set) var shouldPlaySound = false
    public init() {}
    public mutating func update(at now: Date, inside: Bool, eligible: Bool) -> Bool {
        shouldPlaySound = false
        guard inside && eligible else { entered = nil; lastGiggle = nil; return false }
        if entered == nil { entered = now }
        guard now.timeIntervalSince(entered ?? now) >= 1 else { return false }
        if lastGiggle == nil || now.timeIntervalSince(lastGiggle ?? now) >= 2.4 {
            lastGiggle = now; shouldPlaySound = true
        }
        return true
    }
}
