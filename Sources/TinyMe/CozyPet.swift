import SwiftUI

struct LittleSmile: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(); path.move(to: .zero)
        path.addQuadCurve(to: CGPoint(x: rect.width, y: 0), control: CGPoint(x: rect.midX, y: rect.height))
        return path
    }
}

/// Lightweight offline companion while a personalized pack is being created.
struct CozyPet: View {
    let time: Double
    let activity: String
    let dog: Bool
    private let fur = Color(red: 0.97, green: 0.73, blue: 0.46)
    private let cream = Color(red: 1, green: 0.94, blue: 0.82)
    private let ink = Color(red: 0.29, green: 0.22, blue: 0.25)
    private var asleep: Bool { activity == "sleep" }
    private var happy: Bool { ["happy", "celebrate", "landing"].contains(activity) }
    private var blink: Bool { asleep || happy || (time > 0 && time.truncatingRemainder(dividingBy: 4.8) < 0.17) }
    private var walk: Double { activity.hasPrefix("walk-") ? sin(time * 8) : 0 }
    var body: some View {
        ZStack {
            Ellipse().fill(ink.opacity(0.10)).frame(width: 100, height: 9).offset(y: 89)
            ZStack {
                Capsule().fill(fur.gradient).frame(width: 20, height: 63)
                    .rotationEffect(.degrees(35 + sin(time * (dog ? 5 : 2)) * 13), anchor: .bottom).offset(x: 47, y: 40)
                Ellipse().fill(fur.gradient).frame(width: 87, height: 93).offset(y: 35)
                Ellipse().fill(cream).frame(width: 52, height: 63).offset(y: 39)
                HStack(spacing: 18) {
                    Capsule().fill(cream).frame(width: 28, height: 35).offset(y: walk * 5)
                    Capsule().fill(cream).frame(width: 28, height: 35).offset(y: -walk * 5)
                }.offset(y: 73)
                ears
                Ellipse().fill(fur.gradient).frame(width: 117, height: 98).offset(y: -23)
                Ellipse().fill(cream).frame(width: 85, height: 62).offset(y: -7)
                HStack(spacing: 34) { eye; eye }.offset(y: -26)
                HStack(spacing: 67) {
                    Ellipse().fill(.pink.opacity(0.35)).frame(width: 17, height: 9)
                    Ellipse().fill(.pink.opacity(0.35)).frame(width: 17, height: 9)
                }.offset(y: -7)
                RoundedRectangle(cornerRadius: 4).fill(dog ? ink : Color(red: 0.88, green: 0.49, blue: 0.49))
                    .frame(width: dog ? 13 : 9, height: 7).offset(y: -9)
                Text(activity == "dragged" ? "o" : (happy ? "ᴗ" : "ω"))
                    .font(.system(size: happy ? 23 : 17, weight: .medium, design: .rounded)).foregroundStyle(ink).offset(y: 1)
                if !dog {
                    whiskers.offset(x: -42, y: -4)
                    whiskers.scaleEffect(x: -1).offset(x: 42, y: -4)
                }
                Capsule().fill(Color(red: 0.54, green: 0.76, blue: 0.66)).frame(width: 64, height: 13).offset(y: 20)
                RoundedRectangle(cornerRadius: 4).fill(Color(red: 0.54, green: 0.76, blue: 0.66))
                    .frame(width: 22, height: 23).rotationEffect(.degrees(45)).offset(x: 12, y: 27)
                Capsule().fill(fur).frame(width: 23, height: 39)
                    .rotationEffect(.degrees(activity == "wave" ? -135 + sin(time * 7) * 18 : -12), anchor: .top).offset(x: 39, y: 40)
                Capsule().fill(fur).frame(width: 23, height: 39).rotationEffect(.degrees(12), anchor: .top).offset(x: -39, y: 40)
                if asleep {
                    RoundedRectangle(cornerRadius: 16).fill(Color(red: 0.77, green: 0.70, blue: 0.89)).frame(width: 124, height: 68).offset(y: 55)
                    Text("z z z").font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundStyle(ink.opacity(0.6)).offset(x: 49, y: -72 - sin(time) * 4)
                }
                prop
            }
            .scaleEffect(x: 1, y: 1 + sin(time * 1.8) * 0.006, anchor: .bottom)
            .offset(y: happy ? -abs(sin(time * 4)) * 5 : sin(time * 1.8) * 0.6)
        }.frame(width: 210, height: 205)
    }
    private var ears: some View {
        HStack(spacing: dog ? 64 : 50) {
            ForEach(0..<2) { side in
                if dog {
                    Capsule().fill(Color(red: 0.76, green: 0.47, blue: 0.28)).frame(width: 33, height: 67)
                        .rotationEffect(.degrees(side == 0 ? 17 : -17))
                } else {
                    RoundedRectangle(cornerRadius: 7).fill(fur).frame(width: 36, height: 47)
                        .overlay(RoundedRectangle(cornerRadius: 5).fill(Color.pink.opacity(0.3)).padding(9))
                        .rotationEffect(.degrees(side == 0 ? -24 : 24))
                }
            }
        }.offset(y: dog ? -34 : -63)
    }
    @ViewBuilder private var eye: some View {
        if blink { LittleSmile().stroke(ink, style: StrokeStyle(lineWidth: 2.6, lineCap: .round)).frame(width: 12, height: 5).rotationEffect(.degrees(happy ? 180 : 0)) }
        else { Ellipse().fill(ink).frame(width: 12, height: 17).overlay(alignment: .topLeading) { Circle().fill(.white).frame(width: 4, height: 4).offset(x: 2, y: 2) } }
    }
    private var whiskers: some View {
        VStack(spacing: 5) { Capsule().fill(ink.opacity(0.45)).frame(width: 18, height: 1.3); Capsule().fill(ink.opacity(0.45)).frame(width: 16, height: 1.3) }
    }
    @ViewBuilder private var prop: some View {
        switch activity {
        case "water": Text("💧").font(.system(size: 30)).offset(x: 46, y: 26)
        case "meal": Text("🥣").font(.system(size: 36)).offset(y: 53)
        case "read": Text("📖").font(.system(size: 40)).offset(y: 49)
        case "work", "focus": Text("💻").font(.system(size: 50)).offset(y: 59)
        case "exercise": Text("🏋️").font(.system(size: 28)).offset(x: 49, y: 42)
        default: EmptyView()
        }
    }
}
