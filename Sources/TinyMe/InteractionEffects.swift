import SwiftUI
import RoutineCore

/// Style-independent accents also work with imported people and animal packs.
struct InteractionEffects: View {
    let activity: String
    let age: Double
    let still: Bool
    let fallbackTears: Bool
    var body: some View {
        ZStack {
            if activity == "teary" && fallbackTears {
                ForEach(0..<4) { index in
                    let phase = (age * 1.6 + Double(index % 2) * 0.5).truncatingRemainder(dividingBy: 1)
                    Tear().fill(Color(red: 0.35, green: 0.75, blue: 1).opacity(still ? 0.85 : 1 - phase * 0.8))
                        .frame(width: 6, height: 10)
                        .offset(x: (index < 2 ? -1 : 1) * (24 + phase * 9), y: -42 + phase * 38)
                }
                Text("♡").font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.pink.opacity(0.7)).offset(x: 52, y: -60)
            } else if activity == "happy" || activity == "giggle" || activity == "celebrate" {
                ForEach(0..<5) { index in
                    floatingHeart(index)
                }
                if activity == "celebrate" {
                    ForEach(0..<4) { index in sparkle(index) }
                }
            } else if activity == "wave" {
                let hello = GreetingMotion(elapsed: age, still: still)
                ZStack {
                    ForEach(0..<4) { index in sparkle(index) }
                    Image(systemName: "heart.fill").font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color(red: 1, green: 0.34, blue: 0.50))
                        .shadow(color: .white, radius: 1)
                        .rotationEffect(.degrees(15)).offset(x: 49, y: -75 - hello.lift * 0.6)
                }.opacity(hello.sparkle)
            } else if activity == "dragged" {
                ForEach(0..<3) { index in
                    let angle = Double(index) * 32 + 15
                    let reaction = PickupMotion(elapsed: age, still: still)
                    Capsule().fill(index == 1 ? Color.orange : Color(red: 1, green: 0.78, blue: 0.39))
                        .frame(width: 5, height: index == 1 ? 15 : 9)
                        .overlay(Capsule().stroke(.white, lineWidth: 1.3))
                        .scaleEffect(0.75 + reaction.surprise * 0.25).rotationEffect(.degrees(angle))
                        .opacity(reaction.surprise)
                        .offset(x: 46 + sin(angle * .pi / 180) * 28, y: -54 - cos(angle * .pi / 180) * 28)
                }
            } else if activity == "landing" && age < 0.54 && !still {
                ForEach(0..<6) { index in
                    let phase = min(1, age / 0.54)
                    let step = Double(index % 3)
                    let side = index < 3 ? -1.0 : 1.0
                    Circle().fill(.white.opacity(0.95)).frame(width: 13 - step * 3)
                        .shadow(color: TinyPalette.ink.opacity(0.25), radius: 1)
                        .offset(x: side * (39 + step * 11 + phase * 19), y: 81 - sin(phase * .pi) * (7 + step * 7))
                        .opacity(1 - phase)
                }
            }
        }.frame(width: 210, height: 205).accessibilityHidden(true)
    }

    private func floatingHeart(_ index: Int) -> some View {
        let phase = still ? Double(index + 1) / 6 : (age * 0.61 + Double(index) / 5).truncatingRemainder(dividingBy: 1)
        let side = index.isMultiple(of: 2) ? 1.0 : -1.0
        let drift = sin(phase * .pi * 2 + Double(index)) * 6
        let x = side * (59 + phase * 17 + drift)
        let scale = still ? 1 : min(1, phase * 6) * (1 + 0.12 * sin(phase * 9))
        return Image(systemName: "heart.fill")
            .font(.system(size: index % 3 == 0 ? 16 : 12, weight: .bold))
            .foregroundStyle(index.isMultiple(of: 3) ? Color(red: 1, green: 0.55, blue: 0.64) : Color(red: 0.96, green: 0.27, blue: 0.48))
            .overlay(alignment: .topLeading) { Capsule().fill(.white.opacity(0.95)).frame(width: 3, height: 2).padding(3) }
            .shadow(color: .white, radius: 1).shadow(color: .pink.opacity(0.25), radius: 2, y: 1)
            .scaleEffect(scale).rotationEffect(.degrees(side * (10 + drift)))
            .opacity(still ? 0.9 : min(1, (1 - phase) * 3))
            .offset(x: x, y: 6 - phase * 96)
    }

    private func sparkle(_ index: Int) -> some View {
        let pulse = still ? 0.9 : 0.72 + sin(age * 5 + Double(index) * 1.9) * 0.3
        let x: [Double] = [-67, -83, 65, 80]
        let y: [Double] = [-60, -39, -50, -12]
        return Image(systemName: "sparkle").font(.system(size: index.isMultiple(of: 2) ? 19 : 12, weight: .medium))
            .foregroundStyle(index == 1 || index == 2 ? Color(red: 1, green: 0.48, blue: 0.58) : Color(red: 1, green: 0.74, blue: 0.19))
            .shadow(color: .white, radius: 1).scaleEffect(pulse)
            .rotationEffect(.degrees(pulse * 25 - 12)).offset(x: x[index], y: y[index] - pulse * 4)
    }
}
private struct Tear: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY * 0.65), control: CGPoint(x: rect.maxX, y: rect.midY))
        path.addCurve(to: CGPoint(x: rect.minX, y: rect.maxY * 0.65), control1: CGPoint(x: rect.maxX, y: rect.maxY * 1.15), control2: CGPoint(x: rect.minX, y: rect.maxY * 1.15))
        path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.midY))
        return path
    }
}
