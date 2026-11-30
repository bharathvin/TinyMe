import Foundation

/// A bounded, deterministic ball toss → chase → carry home → celebration sequence.
public struct FetchGame {
    public enum Phase: String { case resting, flying, chasing, returning, celebrating }
    public private(set) var phase: Phase = .resting
    public private(set) var ballX: Double
    public private(set) var ballY: Double
    public private(set) var petX: Double
    private var velocityX = 0.0
    private var velocityY = 0.0
    private var elapsed = 0.0
    public let bounds: ClosedRange<Double>
    public let floor: Double
    public let ceiling: Double
    public init(ownerX: Double, petX: Double, bounds: ClosedRange<Double>, floor: Double, ceiling: Double? = nil) {
        self.bounds = bounds; self.floor = floor; self.ceiling = max(floor, ceiling ?? floor + 600)
        self.petX = min(bounds.upperBound, max(bounds.lowerBound, petX))
        ballX = min(bounds.upperBound, max(bounds.lowerBound, ownerX + 45)); ballY = floor
    }
    public mutating func toss(x: Double, y: Double, velocityX: Double, velocityY: Double) {
        ballX = clamp(x); ballY = min(ceiling, max(floor, y))
        self.velocityX = min(850, max(-850, velocityX)); self.velocityY = min(900, max(-700, velocityY))
        phase = .flying; elapsed = 0
    }
    public mutating func cancel() { phase = .resting; ballY = floor; velocityX = 0; velocityY = 0; elapsed = 0 }
    public mutating func placePet(at x: Double) { petX = clamp(x) }
    public mutating func step(seconds: Double, ownerX: Double) {
        let dt = min(0.05, max(0, seconds)); elapsed += dt
        switch phase {
        case .resting: break
        case .flying:
            velocityY -= 1250 * dt
            ballX += velocityX * dt; ballY += velocityY * dt
            if ballY > ceiling { ballY = ceiling; velocityY = -abs(velocityY) * 0.5 }
            if ballX < bounds.lowerBound || ballX > bounds.upperBound { ballX = clamp(ballX); velocityX *= -0.6 }
            if ballY <= floor {
                ballY = floor; velocityY = abs(velocityY) * 0.42; velocityX *= 0.65
                if velocityY < 75 { phase = .chasing; elapsed = 0 }
            }
            if elapsed > 4 { ballY = floor; phase = .chasing; elapsed = 0 }
            movePet(toward: ballX, dt: dt)
        case .chasing:
            movePet(toward: ballX, dt: dt)
            if abs(petX - ballX) < 10 { phase = .returning; elapsed = 0 }
        case .returning:
            let home = homeX(ownerX: ownerX)
            movePet(toward: home, dt: dt)
            ballX = clamp(petX + (ownerX >= petX ? 22 : -22)); ballY = min(ceiling, floor + 66)
            if abs(petX - home) < 3 { phase = .celebrating; elapsed = 0; ballY = floor }
        case .celebrating:
            if elapsed >= 2 { phase = .resting; elapsed = 0 }
        }
    }
    public func homeX(ownerX: Double) -> Double {
        clamp(ownerX + (bounds.upperBound - ownerX >= 125 ? 125 : -125))
    }
    private func clamp(_ x: Double) -> Double { min(bounds.upperBound, max(bounds.lowerBound, x)) }
    private mutating func movePet(toward target: Double, dt: Double) {
        let difference = target - petX
        petX = clamp(petX + min(abs(difference), 185 * dt) * (difference < 0 ? -1 : 1))
    }
}
