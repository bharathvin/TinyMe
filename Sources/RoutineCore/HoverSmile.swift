import Foundation

/// The pointer must dwell inside the companion and keep moving in screen coordinates.
/// Moving a window underneath a parked pointer must never count as a stroke.
public struct HoverSmile {
    private var entered: Date?
    private var anchor: CGPoint?
    private var lastMotion: Date?
    private var lastGiggle: Date?
    private var active = false
    private var strokes = PettingGesture()
    private var patUntil = Date.distantPast
    public private(set) var shouldPlaySound = false
    public private(set) var isPatted = false
    public init() {}

    /// Card previews receive pointer events only when the cursor moves. Their animation
    /// clock can use this same deadline to stop between events.
    public func isActive(at now: Date) -> Bool {
        guard let entered, let lastMotion else { return false }
        // Bridge a few missed 30 Hz samples on a slow stroke, never a sustained pause.
        return lastMotion.timeIntervalSince(entered) >= 1 && now.timeIntervalSince(lastMotion) < 0.13
    }

    public mutating func update(at now: Date, pointer: CGPoint, inside: Bool, eligible: Bool, pats: Bool = true) -> Bool {
        shouldPlaySound = false
        guard inside && eligible else {
            entered = nil
            anchor = nil
            lastMotion = nil
            lastGiggle = nil
            return rest()
        }
        if let anchor {
            if hypot(pointer.x - anchor.x, pointer.y - anchor.y) >= 1 {
                self.anchor = pointer
                lastMotion = now
            }
            guard isActive(at: now) else { return rest() }
        } else {
            anchor = pointer
            entered = now
            return rest()
        }

        let sinceLaugh = now.timeIntervalSince(lastGiggle ?? .distantPast)
        if sinceLaugh >= 2.4 || (!active && sinceLaugh >= 0.7) {
            lastGiggle = now
            shouldPlaySound = true
        }
        active = true
        if strokes.sample(x: pointer.x, y: pointer.y, at: now, eligible: pats) {
            patUntil = now.addingTimeInterval(1.2)
        }
        isPatted = pats && now < patUntil
        return true
    }

    private mutating func rest() -> Bool {
        active = false
        strokes.reset()
        isPatted = false
        patUntil = .distantPast
        return false
    }
}
