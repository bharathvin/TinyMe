import SwiftUI
import RoutineCore

extension CharacterLibrary {
    /// Find the extended fingertips in the upper third of the raised-hand pose.
    /// This is sampled once per high-five, so a mirrored pack can use either hand.
    var highFiveHand: CGPoint {
        guard let poses = frames["wave"], poses.count == 6,
              let image = poses[2].cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return HighFive.defaultHand
        }
        let size = 128
        var mask = [UInt8](repeating: 0, count: size * size * 4)
        let drawn = mask.withUnsafeMutableBytes { bytes -> Bool in
            guard let context = CGContext(data: bytes.baseAddress, width: size, height: size,
                bitsPerComponent: 8, bytesPerRow: size * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
            return true
        }
        guard drawn else { return HighFive.defaultHand }
        for distance in stride(from: 58, through: 28, by: -1) {
            for sign in [-1, 1] {
                let x = 64 + sign * distance
                let rows = (8...41).filter { mask[($0 * size + x) * 4 + 3] > 155 }
                guard rows.count >= 3 else { continue }
                let y = rows[rows.count / 2]
                return CGPoint(x: Double(sign) * (Double(distance) * 170 / 128 - 3),
                               y: Double(64 - y) * 170 / 128)
            }
        }
        return HighFive.defaultHand
    }
}

struct HighFiveOwner: View {
    @ObservedObject var library: CharacterLibrary
    let gesture: HighFive
    let pose: HighFive.Pose

    var body: some View {
        let frames = library.frames["wave"] ?? []
        let image = frames.count == 6 ? frames[pose.ownerFrame] : library.frames["happy"]?.first ?? library.frames["idle"]?.first
        ZStack {
            Ellipse().fill(.black.opacity(0.13)).frame(width: 82, height: 8).blur(radius: 1.3).offset(y: 81)
            if let image {
                Image(nsImage: image).resizable().interpolation(library.name.contains("Pocket Pixels") ? .none : .high)
                    .scaledToFit().frame(width: 170, height: 190)
                    .scaleEffect(x: (gesture.flipOwner && frames.count == 6) ? -1 : 1, y: 1)
                    .offset(y: -pose.lift)
            }
            if pose.sparkle > 0 {
                let progress = pose.sparkle
                ZStack {
                    ForEach(0..<7) { i in
                        let angle = Double(i) * 2 * .pi / 7
                        let reach = 8 + 21 * sqrt(progress)
                        Capsule().fill(i.isMultiple(of: 2) ? Color.yellow : .white)
                            .frame(width: 3, height: 9 * (1 - progress) + 2)
                            .rotationEffect(.radians(angle))
                            .offset(x: sin(angle) * reach, y: -cos(angle) * reach)
                    }
                    Image(systemName: "heart.fill").font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(red: 1, green: 0.27, blue: 0.46))
                        .shadow(color: .white, radius: 2)
                        .offset(y: -24 * progress)
                }
                .opacity(min(1, (1 - progress) * 2))
                .offset(x: gesture.side * abs(gesture.hand.x), y: -gesture.hand.y - 6)
            }
        }.frame(width: 210, height: 205)
    }
}

struct HighFivePet: View {
    let gesture: HighFive
    let pose: HighFive.Pose

    var body: some View {
        let pet: BuiltinNeighbor = gesture.dog ? .dog : .cat
        if let image = PixelPetFrames.shared.image(neighbor: pet, time: 0, activity: "wave", waveFrame: pose.petFrame) {
            Image(nsImage: image).resizable().interpolation(.none).scaledToFit()
                .frame(width: 280, height: 250)
                .scaleEffect(x: gesture.flipPet ? -0.65 : 0.65, y: 0.65)
                .frame(width: 176, height: 160)
        }
    }
}
