import Foundation

/// Choreography for the six drawing slots in a TinyMe greeting.
/// Contact poses keep the shoes planted. The two airborne arcs share the same baseline.
public struct GreetingMotion: Equatable {
    public static let duration = 2.1
    public static let cycle = 4.6
    public let frame: Int
    public let lift: Double
    public let tilt: Double
    public let sparkle: Double
    public let resting: Bool

    public init(elapsed: Double, still: Bool = false) {
        if still {
            frame = 2; lift = 0; tilt = 0; sparkle = 1; resting = false
            return
        }
        let t = max(0, elapsed.isFinite ? elapsed : 0).truncatingRemainder(dividingBy: Self.cycle)
        func arc(_ start: Double, _ end: Double) -> Double {
            let u = (t - start) / (end - start)
            return (0...1).contains(u) ? 4 * u * (1 - u) : 0
        }
        // A quick knee dip, a high hello, two wrist flicks and a smaller answering skip.
        switch t {
        case ..<0.14: frame = 0
        case ..<0.26: frame = 1
        case ..<0.49: frame = 2
        case ..<0.67: frame = 3
        case ..<0.83: frame = 2
        case ..<1.01: frame = 3
        case ..<1.22: frame = 2
        case ..<1.42: frame = 3
        case ..<1.64: frame = 4
        default: frame = 5
        }
        let first = arc(0.14, 0.63), second = arc(0.84, 1.23)
        lift = first * 16 + second * 8
        tilt = -2 * arc(0, 0.14) + 3.5 * first - 2 * arc(0.63, 0.84) + 2.5 * second - arc(1.23, 1.55)
        sparkle = min(1, max(0, (t - 0.12) * 7)) * min(1, max(0, (1.85 - t) * 3))
        resting = t >= Self.duration
    }
}
