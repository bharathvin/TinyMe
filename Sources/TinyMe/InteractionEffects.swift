import SwiftUI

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
            } else if activity == "happy" || activity == "giggle" {
                ForEach(0..<3) { index in
                    let phase = still ? Double(index) / 3 : (age * 0.65 + Double(index) / 3).truncatingRemainder(dividingBy: 1)
                    Image(systemName: "heart.fill").font(.system(size: 9 + Double(index % 2) * 3))
                        .foregroundStyle(Color.pink.opacity(still ? 0.6 : (1 - phase) * 0.8))
                        .offset(x: Double(index - 1) * 48, y: -35 - phase * 48)
                }
            } else if activity == "wave" {
                ForEach(0..<2) { index in
                    Image(systemName: "sparkle").font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.pink.opacity(still ? 0.5 : 0.45 + sin(age * 5 + Double(index) * 2) * 0.2))
                        .offset(x: index == 0 ? -57 : 58, y: index == 0 ? -45 : -22)
                }
            } else if activity == "dragged" {
                ForEach(0..<2) { index in
                    Text(index == 0 ? "!" : "︕").font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 0.53, green: 0.67, blue: 0.87))
                        .opacity(still ? 0.8 : 0.5 + sin(age * 5 + Double(index) * 2) * 0.3)
                        .offset(x: index == 0 ? -65 : 64, y: index == 0 ? -38 : -8)
                }
            } else if activity == "landing" && age < 0.65 {
                ForEach(0..<2) { index in
                    Ellipse().stroke(Color.purple.opacity((1 - age / 0.65) * 0.35), lineWidth: 2)
                        .frame(width: 13 + age * 28, height: 5 + age * 8)
                        .offset(x: (index == 0 ? -1 : 1) * (40 + age * 18), y: 85)
                }
            }
        }.frame(width: 210, height: 205).accessibilityHidden(true)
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
