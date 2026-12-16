import Foundation

/// The pickup sheet is a set of poses, not six equally spaced movie frames.
/// Pass through center on the return swing. Blink for just a beat on alternate passes.
public struct PickupMotion: Equatable {
    public let frame: Int
    public let tilt: Double
    public let drop: Double
    public let surprise: Double

    public init(elapsed: Double, still: Bool = false) {
        guard !still, elapsed.isFinite, elapsed > 0 else {
            frame = 0; tilt = 0; drop = 0; surprise = 1
            return
        }
        let t = elapsed.truncatingRemainder(dividingBy: 3.6)
        let phase = t.truncatingRemainder(dividingBy: 1.8)
        switch phase {
        case ..<0.16: frame = 0
        case ..<0.33: frame = 1
        case ..<0.58: frame = 2
        case ..<0.76: frame = 1
        case ..<0.86: frame = t < 1.8 ? 3 : 0
        case ..<0.96: frame = 0
        case ..<1.16: frame = 4
        case ..<1.40: frame = 5
        case ..<1.60: frame = 4
        default: frame = 0
        }
        let swing = sin(phase * .pi / 0.9)
        tilt = swing * (1.2 + 2.8 * exp(-elapsed * 1.6))
        drop = 3 * (1 - exp(-elapsed * 8) * cos(elapsed * 19)) - 1.4 * swing * swing
        surprise = max(0, min(1, (0.83 - elapsed) / 0.38))
    }
}
