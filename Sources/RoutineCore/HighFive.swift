import Foundation

/// Both windows sample this same short gesture. Coordinates are in desktop points,
/// with the hand measured from the center of the unscaled character, positive up.
public struct HighFive {
    public static let contact = 0.46
    public static let duration = 1.04
    public static let defaultHand = CGPoint(x: -48, y: 54)
    public let started: Date
    public let dog: Bool
    public let hand: CGPoint
    public let side: Double
    public let ownerX: Double
    public let homeX: Double
    public let scale: Double
    public let petLift: Double
    public let contactX: Double

    public init(started: Date, ownerX: Double, homeX: Double, scale: Double, dog: Bool,
                hand: CGPoint = HighFive.defaultHand) {
        self.started = started
        self.ownerX = ownerX
        self.homeX = homeX
        self.scale = scale
        self.dog = dog
        self.hand = hand
        side = homeX < ownerX ? -1 : 1
        // The dog's paw sits above the center of its tile, the kitten's just below it.
        // The character's center is 82.5 points above the floor, the friend's is 54.
        petLift = max(0, (82.5 + hand.y + 6) * scale - (dog ? 61 : 46))
        contactX = ownerX + side * min(abs(homeX - ownerX), abs(hand.x) * scale + 45)
    }

    public var flipOwner: Bool { hand.x * side < 0 }
    public var flipPet: Bool { dog ? side > 0 : side < 0 }

    public struct Pose {
        public let ownerFrame: Int
        public let petFrame: Int
        public let lift: Double
        public let petX: Double
        public let petY: Double
        public let sparkle: Double
    }

    public func pose(at time: Date) -> Pose {
        let t = max(0, time.timeIntervalSince(started))
        let ownerFrame: Int
        let petFrame: Int
        switch t {
        case ..<0.16: ownerFrame = 0; petFrame = 0
        case ..<0.29: ownerFrame = 1; petFrame = 1
        case ..<0.36: ownerFrame = 2; petFrame = 2
        case ..<0.53: ownerFrame = 2; petFrame = 4
        case ..<0.64: ownerFrame = 3; petFrame = 3
        case ..<0.77: ownerFrame = 4; petFrame = 5
        default: ownerFrame = 5; petFrame = 0
        }
        // One gravity-shaped hop toward the hand and back to the starting spot.
        let phase = min(1, abs(t - Self.contact) / 0.30)
        let jump = 1 - phase * phase
        let reach = (1 + cos(phase * .pi)) / 2
        let burst = (t - Self.contact) / 0.32
        return Pose(ownerFrame: ownerFrame, petFrame: petFrame, lift: 6 * jump,
                    petX: homeX + (contactX - homeX) * reach, petY: petLift * jump,
                    sparkle: (0...1).contains(burst) ? burst : 0)
    }
}
