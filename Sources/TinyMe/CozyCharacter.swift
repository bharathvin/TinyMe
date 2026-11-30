import SwiftUI

// Layered artwork keeps all poses consistent and allows soft, continuous movement.
struct CozyCharacter: View {
    let time: Double
    let activity: String
    let sweater: Int
    private let skin = Color(red: 1, green: 0.81, blue: 0.70)
    private let cocoa = Color(red: 0.30, green: 0.20, blue: 0.24)
    private let hair = Color(red: 0.37, green: 0.25, blue: 0.26)
    private let lilac = Color(red: 0.76, green: 0.66, blue: 0.90)
    private var shirt: Color { [lilac, Color(red: 0.68, green: 0.80, blue: 0.69), Color(red: 0.96, green: 0.72, blue: 0.69)][min(2, max(0, sweater))] }
    private var breath: Double { sin(time * 1.9) }
    private var blink: Bool { activity == "sleep" || (time > 0 && time.truncatingRemainder(dividingBy: 5.3) < 0.18) }
    private var joyful: Bool { ["celebrate", "stretch", "happy", "landing"].contains(activity) }
    private var walking: Bool { activity.hasPrefix("walk-") }
    private var armAngle: Double {
        switch activity {
        case "wave": return -135 + sin(time * 6) * 13
        case "stretch": return -150 + sin(time * 1.5) * 8
        case "exercise": return -70 + sin(time * 3) * 26
        case "water": return -105 + sin(time * 1.5) * 7
        default: return -12
        }
    }

    var body: some View {
        ZStack {
            Ellipse().fill(cocoa.opacity(0.10)).frame(width: 91, height: 10).offset(y: 88)
                .scaleEffect(activity == "celebrate" ? 0.9 + abs(sin(time * 4)) * 0.1 : 1)
            ZStack {
                bodyAndArms
                head.rotationEffect(.degrees(activity == "sleep" ? -9 : sin(time * 0.75) * 1.8), anchor: .bottom)
                    .offset(y: -30)
                props
            }
            .scaleEffect(x: 1 - breath * 0.002, y: 1 + breath * 0.006, anchor: .bottom)
            .offset(y: activity == "celebrate" ? -abs(sin(time * 4)) * 7 : breath * 0.8)
            .animation(.spring(response: 0.65, dampingFraction: 0.8), value: activity)
            accents
        }.frame(width: 210, height: 205)
    }

    private var bodyAndArms: some View {
        ZStack {
            Capsule().fill(cocoa).frame(width: 20, height: 26).rotationEffect(.degrees(walking ? sin(time * 6) * 20 : 0)).offset(x: -17, y: 69)
            Capsule().fill(cocoa).frame(width: 20, height: 26).rotationEffect(.degrees(walking ? -sin(time * 6) * 20 : 0)).offset(x: 17, y: 69)
            Capsule().fill(Color(red: 1, green: 0.94, blue: 0.83)).frame(width: 30, height: 15).offset(x: -20, y: 81 - (walking ? max(0, sin(time * 6)) * 5 : 0))
            Capsule().fill(Color(red: 1, green: 0.94, blue: 0.83)).frame(width: 30, height: 15).offset(x: 20, y: 81 - (walking ? max(0, -sin(time * 6)) * 5 : 0))
            RoundedRectangle(cornerRadius: 26).fill(shirt.gradient).frame(width: 77, height: 65).offset(y: 41)
            RoundedRectangle(cornerRadius: 6).stroke(.white.opacity(0.27), lineWidth: 1.5).frame(width: 27, height: 16).offset(y: 54)
            arm.rotationEffect(.degrees(activity == "stretch" ? 150 + sin(time * 1.5) * 8 : 16), anchor: .top)
                .offset(x: -39, y: 43)
            arm.rotationEffect(.degrees(armAngle), anchor: .top).offset(x: 39, y: 43)
        }
    }

    private var arm: some View {
        VStack(spacing: -8) {
            Capsule().fill(shirt.gradient).frame(width: 22, height: 34)
            Circle().fill(skin.gradient).frame(width: 18, height: 18)
        }
    }

    private var head: some View {
        ZStack {
            Ellipse().fill(hair).frame(width: 119, height: 113).offset(y: -3)
            HStack(spacing: 91) {
                Circle().fill(skin).frame(width: 18, height: 22)
                Circle().fill(skin).frame(width: 18, height: 22)
            }.offset(y: 13)
            RoundedRectangle(cornerRadius: 49).fill(skin.gradient).frame(width: 108, height: 99).offset(y: 5)
            // Soft sculpted fringe, a tiny tuft, and a warm highlight.
            Ellipse().fill(hair).frame(width: 74, height: 39).rotationEffect(.degrees(-21)).offset(x: -22, y: -39)
            Ellipse().fill(hair).frame(width: 62, height: 37).rotationEffect(.degrees(27)).offset(x: 24, y: -39)
            Ellipse().fill(hair).frame(width: 28, height: 23).rotationEffect(.degrees(-28)).offset(x: -10, y: -58)
            Capsule().fill(.white.opacity(0.09)).frame(width: 27, height: 5).rotationEffect(.degrees(-26)).offset(x: -27, y: -44)
            HStack(spacing: 27) { eye; eye }.offset(y: 9)
            HStack(spacing: 46) {
                Ellipse().fill(Color(red: 0.98, green: 0.56, blue: 0.59).opacity(0.48)).frame(width: 20, height: 10)
                Ellipse().fill(Color(red: 0.98, green: 0.56, blue: 0.59).opacity(0.48)).frame(width: 20, height: 10)
            }.offset(y: 25)
            if joyful {
                Ellipse().fill(cocoa).frame(width: 12, height: 11)
                    .overlay(alignment: .bottom) { Ellipse().fill(Color.pink.opacity(0.65)).frame(width: 7, height: 4) }.offset(y: 28)
            } else {
                LittleSmile().stroke(cocoa, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .frame(width: 11, height: 6).offset(y: 27)
            }
        }.frame(width: 125, height: 125)
    }

    @ViewBuilder private var eye: some View {
        if blink || joyful {
            LittleSmile().stroke(cocoa, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                .frame(width: 10, height: 4).rotationEffect(.degrees(joyful ? 180 : 0))
        } else {
            Capsule().fill(cocoa).frame(width: 10, height: 15)
                .overlay(alignment: .topLeading) { Circle().fill(.white.opacity(0.95)).frame(width: 3.5, height: 3.5).offset(x: 2, y: 2) }
        }
    }

    @ViewBuilder private var props: some View {
        switch activity {
        case "focus":
            ZStack {
                RoundedRectangle(cornerRadius: 7).fill(Color(red: 0.77, green: 0.81, blue: 0.90).gradient).frame(width: 82, height: 44)
                Text("♡").font(.system(size: 19)).foregroundStyle(.white)
                Capsule().fill(cocoa.opacity(0.3)).frame(width: 91, height: 5).offset(y: 24)
            }.rotationEffect(.degrees(-2)).offset(y: 57)
        case "water":
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 8).fill(Color(red: 0.57, green: 0.82, blue: 0.87).gradient).frame(width: 24, height: 41)
                    .overlay(Text("♡").font(.system(size: 13)).foregroundStyle(.white))
                Capsule().fill(.white).frame(width: 17, height: 6).offset(y: -3)
            }.rotationEffect(.degrees(-24 + sin(time * 1.5) * 8)).offset(x: 41, y: -1 + sin(time * 1.5) * 2)
        case "meal":
            ZStack {
                Ellipse().fill(Color(red: 0.66, green: 0.78, blue: 0.62)).frame(width: 47, height: 20).offset(y: -8)
                HStack(spacing: 1) {
                    Circle().fill(Color.orange.opacity(0.8)).frame(width: 13, height: 13)
                    Circle().fill(Color(red: 1, green: 0.95, blue: 0.80)).frame(width: 20, height: 18)
                }.offset(y: -10)
                UnevenBowl().fill(Color(red: 0.98, green: 0.75, blue: 0.68).gradient).frame(width: 60, height: 28)
                Text("♡").font(.system(size: 12)).foregroundStyle(.white).offset(y: 1)
                Capsule().fill(cocoa.opacity(0.65)).frame(width: 4, height: 28).rotationEffect(.degrees(-25 + sin(time * 2) * 15)).offset(x: 40, y: -8 + sin(time * 2) * 4)
            }.offset(y: 48)
        case "read":
            HStack(spacing: 2) {
                RoundedRectangle(cornerRadius: 4).fill(lilac.gradient).frame(width: 34, height: 44).rotationEffect(.degrees(-9))
                RoundedRectangle(cornerRadius: 4).fill(lilac.gradient).frame(width: 34, height: 44).rotationEffect(.degrees(9))
            }.overlay(Text("✦").foregroundStyle(.white.opacity(0.85))).offset(y: 49 + sin(time * 1.2))
        case "sleep":
            RoundedRectangle(cornerRadius: 15).fill(Color(red: 0.88, green: 0.85, blue: 0.96).gradient).frame(width: 75, height: 44)
                .overlay(RoundedRectangle(cornerRadius: 11).stroke(.white.opacity(0.5)).padding(5))
                .rotationEffect(.degrees(-8)).offset(y: 46)
        case "exercise":
            HStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 3).frame(width: 10, height: 24)
                Rectangle().frame(width: 20, height: 6)
                RoundedRectangle(cornerRadius: 3).frame(width: 10, height: 24)
            }.foregroundStyle(Color(red: 0.58, green: 0.66, blue: 0.75))
                .rotationEffect(.degrees(sin(time * 3) * 12)).offset(x: 64, y: 17 + sin(time * 3) * 12)
        case "task":
            RoundedRectangle(cornerRadius: 5).fill(Color(red: 1, green: 0.90, blue: 0.60)).frame(width: 43, height: 43)
                .overlay(Text("♡").font(.system(size: 20)).foregroundStyle(cocoa.opacity(0.7)))
                .rotationEffect(.degrees(-8)).offset(x: 20, y: 42)
        default: EmptyView()
        }
    }

    @ViewBuilder private var accents: some View {
        if activity == "sleep" {
            Text("z").font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundStyle(lilac)
                .offset(x: 70, y: -63 - (sin(time * 1.2) + 1) * 5).opacity(0.6 + sin(time * 1.2) * 0.3)
            Text("·").foregroundStyle(lilac).offset(x: 58, y: -49)
        } else if joyful || activity == "wave" {
            Text("✦").font(.system(size: 17)).foregroundStyle(Color(red: 0.96, green: 0.73, blue: 0.39))
                .rotationEffect(.degrees(sin(time * 2) * 10)).offset(x: -75, y: -49 + sin(time * 2) * 3)
            Text("♡").font(.system(size: 15)).foregroundStyle(Color(red: 0.91, green: 0.60, blue: 0.66))
                .offset(x: 74, y: -65 - sin(time * 2) * 3)
        }
    }
}

private struct LittleSmile: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path(); p.move(to: .zero)
        p.addQuadCurve(to: CGPoint(x: rect.width, y: 0), control: CGPoint(x: rect.midX, y: rect.height))
        return p
    }
}

private struct UnevenBowl: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path(); p.move(to: .zero); p.addLine(to: CGPoint(x: r.maxX, y: 0))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.maxY), control: CGPoint(x: r.maxX - 2, y: r.maxY))
        p.addQuadCurve(to: .zero, control: CGPoint(x: 2, y: r.maxY)); p.closeSubpath(); return p
    }
}
