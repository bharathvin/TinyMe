import Foundation

/// Seconds from the start of one voice cue. Both voice tones share the same beats.
/// A second laugh starts only when another cue is triggered, never on a frame loop.
public struct ReactionMotion {
    public let frame: Int
    public let lift: Double
    public let tilt: Double

    public init?(activity: String, elapsed: Double, still: Bool = false) {
        let t = !still && elapsed.isFinite ? max(0, elapsed) : 0
        func pulse(_ center: Double, _ width: Double) -> Double {
            guard !still, abs(t - center) < width else { return 0 }
            return (1 + cos(.pi * (t - center) / width)) / 2
        }

        switch activity {
        case "giggle":
            // Smile between breaths, then settle back into the tucked-hands pose.
            switch t {
            case ..<0.045: frame = 0
            case ..<0.155: frame = 1
            case ..<0.215: frame = 0
            case ..<0.335: frame = 2
            case ..<0.397: frame = 3
            case ..<0.528: frame = 5
            case ..<0.605: frame = 4
            default: frame = 0
            }
            let first = pulse(0.105, 0.093)
            let second = pulse(0.282, 0.094)
            let last = pulse(0.47, 0.115)
            lift = 3.2 * first + 4 * second + 2.4 * last
            tilt = -1.4 * first + 1.7 * second - last
        case "dragged":
            frame = PickupMotion(elapsed: t, still: still).frame
            lift = 2.6 * pulse(0.22, 0.18)
            tilt = 0
        case "teary":
            // Pout, two sobs, a quiet catch of breath, wipe, then a relieved smile.
            switch t {
            case ..<0.145: frame = 0
            case ..<0.51: frame = 1
            case ..<0.96: frame = 2
            case ..<1.34: frame = 3
            case ..<2.03: frame = 4
            default: frame = 5
            }
            let first = pulse(0.315, 0.16)
            let second = pulse(0.635, 0.18)
            lift = 1.8 * first + 2.4 * second + pulse(1.09, 0.09)
            tilt = (first + second) * sin(t * 39) * 1.25
        default:
            return nil
        }
    }
}
