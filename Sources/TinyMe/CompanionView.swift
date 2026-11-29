import SwiftUI

private let ink = Color(red: 0.30, green: 0.23, blue: 0.28)
private let cream = Color(red: 1, green: 0.97, blue: 0.92)
private let lavender = Color(red: 0.74, green: 0.65, blue: 0.87)

struct CompanionView: View {
    @ObservedObject var model: CompanionModel
    @Environment(\.accessibilityReduceMotion) var systemReduceMotion

    var body: some View {
        VStack(spacing: 8) {
            Spacer(minLength: 0)
            if model.dashboard {
                dashboard
            } else if let message = model.message {
                VStack(spacing: 8) {
                    Text(message).font(.system(size: 13, weight: .medium, design: .rounded))
                        .multilineTextAlignment(.center)
                    if model.activity == "water" {
                        HStack {
                            Button("Done ♡") { model.act("celebrate", text: "A little care goes a long way.") }
                            Button("Snooze 10 min") { model.scheduleWater(minutes: 10) }
                        }.font(.system(size: 11))
                    }
                }
                .padding(14).frame(maxWidth: 264)
                .background(cream, in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(ink.opacity(0.1)))
                .shadow(color: ink.opacity(0.08), radius: 8, y: 3)
            }
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: model.reduceMotion || systemReduceMotion)) { context in
                CharacterView(time: model.reduceMotion || systemReduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate,
                              activity: model.activity, sweater: model.sweater)
            }
            .frame(width: 210, height: 205)
            .overlay(DragPad { withAnimation(.easeInOut(duration: 0.2)) { model.dashboard.toggle() } })
            .accessibilityLabel("TinyMe companion. Click for dashboard, drag to move.")
            Text("T I N Y M E").font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundStyle(ink.opacity(0.5)).padding(.bottom, 10)
        }
        .padding(.horizontal, 20)
        .frame(width: 340, height: 560)
        .foregroundStyle(ink)
        .tint(Color(red: 0.48, green: 0.36, blue: 0.65))
    }

    private var dashboard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("A little company.").font(.system(size: 19, weight: .bold, design: .rounded))
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Text("One small thing at a time.").font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer()
                Button { model.dashboard = false } label: { Image(systemName: "xmark") }
                    .buttonStyle(.plain).accessibilityLabel("Close dashboard")
            }
            Divider()
            HStack {
                Label("Focus together", systemImage: "sparkles").font(.system(size: 13, weight: .semibold))
                Spacer()
                if model.hasFocus {
                    Text(String(format: "%02d:%02d", model.remaining / 60, model.remaining % 60))
                        .monospacedDigit().font(.system(size: 16, weight: .medium, design: .rounded))
                }
            }
            if model.hasFocus {
                HStack {
                    Button(model.pausedRemaining == nil ? "Pause" : "Resume") {
                        if model.pausedRemaining == nil { model.pauseFocus() } else { model.resumeFocus() }
                    }.buttonStyle(.borderedProminent)
                    Button("End session") { model.stopFocus() }.buttonStyle(.bordered)
                    if model.pausedRemaining != nil { Text("Paused").font(.caption).foregroundStyle(.secondary) }
                }
            } else {
                Button("Start a cozy 25 minutes") { model.startFocus() }
                    .buttonStyle(.borderedProminent).controlSize(.large)
            }
            HStack {
                Label("Water break", systemImage: "drop").font(.system(size: 13, weight: .semibold))
                Spacer()
                if let due = model.waterDue { Text(due, style: .time).font(.caption) }
            }
            HStack {
                Button("In 30 min") { model.scheduleWater(minutes: 30); model.dashboard = false }
                Button("Try now") { model.act("water", text: "A little water break? 💧", seconds: 20); model.dashboard = false }
            }.buttonStyle(.bordered)
            Divider()
            HStack {
                Text("Sweater").font(.caption)
                Spacer()
                ForEach(0..<3) { index in
                    Button { model.sweater = index } label: {
                        Circle().fill([lavender, Color(red: 0.68, green: 0.79, blue: 0.66), Color(red: 0.93, green: 0.68, blue: 0.62)][index])
                            .frame(width: 18, height: 18)
                            .overlay(Circle().stroke(ink.opacity(model.sweater == index ? 0.7 : 0), lineWidth: 2))
                    }.buttonStyle(.plain).accessibilityLabel("Sweater color \(index + 1)")
                }
            }
            Toggle("Quiet animations", isOn: $model.reduceMotion).font(.caption)
            HStack {
                Button("Wave") { model.act("wave", text: "Hi, you. ♡"); model.dashboard = false }
                Button("Goodbye") { model.act("wave", text: "You did enough today. See you soon. ♡", seconds: 12); model.dashboard = false }
            }.buttonStyle(.borderless).font(.caption)
        }
        .frame(width: 260, alignment: .leading)
        .padding(20)
        .environment(\.colorScheme, .light)
        .background(cream, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(ink.opacity(0.1)))
        .shadow(color: ink.opacity(0.12), radius: 10, y: 4)
    }
}

// Original layered vector artwork: no downloaded images, paid assets, or network calls.
struct CharacterView: View {
    let time: Double
    let activity: String
    let sweater: Int
    private var breath: Double { sin(time * 2) }
    private var blink: Bool { time > 0 && time.truncatingRemainder(dividingBy: 4.7) < 0.15 }
    private var shirt: Color { [lavender, Color(red: 0.68, green: 0.79, blue: 0.66), Color(red: 0.93, green: 0.68, blue: 0.62)][min(2, max(0, sweater))] }
    private let skin = Color(red: 0.96, green: 0.77, blue: 0.64)
    private let hair = Color(red: 0.30, green: 0.21, blue: 0.22)

    var body: some View {
        ZStack {
            Ellipse().fill(ink.opacity(0.1)).frame(width: 95, height: 12).offset(y: 88)
            ZStack {
                // Little shoes and legs.
                Capsule().fill(ink).frame(width: 24, height: 31).rotationEffect(.degrees(8)).offset(x: -20, y: 65)
                Capsule().fill(ink).frame(width: 24, height: 31).rotationEffect(.degrees(-8)).offset(x: 20, y: 65)
                Capsule().fill(Color(red: 0.96, green: 0.9, blue: 0.79)).frame(width: 32, height: 16).offset(x: -23, y: 79)
                Capsule().fill(Color(red: 0.96, green: 0.9, blue: 0.79)).frame(width: 32, height: 16).offset(x: 23, y: 79)
                RoundedRectangle(cornerRadius: 28).fill(shirt).frame(width: 81, height: 70).offset(y: 34)
                Capsule().fill(shirt).frame(width: 25, height: 49).rotationEffect(.degrees(18)).offset(x: -43, y: 32)
                Circle().fill(skin).frame(width: 20, height: 20).offset(x: -48, y: 53)
                // Wave pivots around the shoulder, with a rounded mitten at the end.
                ZStack(alignment: .bottom) {
                    Capsule().fill(shirt).frame(width: 25, height: 47)
                    Circle().fill(skin).frame(width: 21, height: 21).offset(y: -34)
                }
                .rotationEffect(.degrees(activity == "wave" ? -135 + sin(time * 9) * 14 : -18), anchor: .bottom)
                .offset(x: 43, y: activity == "wave" ? 17 : 31)
                Ellipse().fill(hair).frame(width: 112, height: 109).offset(y: -33)
                Circle().fill(skin).frame(width: 20, height: 24).offset(x: -50, y: -22)
                Circle().fill(skin).frame(width: 20, height: 24).offset(x: 50, y: -22)
                RoundedRectangle(cornerRadius: 43).fill(skin).frame(width: 96, height: 87).offset(y: -27)
                // Three soft overlapping locks make a simple fringe.
                Ellipse().fill(hair).frame(width: 65, height: 35).rotationEffect(.degrees(-18)).offset(x: -21, y: -65)
                Ellipse().fill(hair).frame(width: 52, height: 33).rotationEffect(.degrees(25)).offset(x: 23, y: -65)
                Ellipse().fill(hair).frame(width: 30, height: 26).rotationEffect(.degrees(-20)).offset(x: -12, y: -79)
                HStack(spacing: 28) {
                    Capsule().fill(ink).frame(width: 7, height: blink ? 2 : 10)
                    Capsule().fill(ink).frame(width: 7, height: blink ? 2 : 10)
                }.offset(y: -28)
                HStack(spacing: 45) {
                    Ellipse().fill(Color.pink.opacity(0.28)).frame(width: 16, height: 8)
                    Ellipse().fill(Color.pink.opacity(0.28)).frame(width: 16, height: 8)
                }.offset(y: -15)
                Smile().stroke(ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .frame(width: 12, height: 7).offset(y: -10)
                if activity == "focus" {
                    RoundedRectangle(cornerRadius: 5).fill(Color(red: 0.78, green: 0.81, blue: 0.86))
                        .frame(width: 83, height: 46).overlay(Text("♡").foregroundStyle(.white)).rotationEffect(.degrees(-3)).offset(y: 52)
                    Capsule().fill(ink.opacity(0.35)).frame(width: 94, height: 5).offset(y: 76)
                }
                if activity == "water" {
                    RoundedRectangle(cornerRadius: 6).fill(Color(red: 0.61, green: 0.83, blue: 0.89))
                        .frame(width: 23, height: 43)
                        .overlay(Text("♡").font(.caption).foregroundStyle(.white))
                        .overlay(alignment: .top) { Capsule().fill(.white).frame(width: 16, height: 6).offset(y: -3) }
                        .rotationEffect(.degrees(-20 + sin(time * 2) * 8)).offset(x: 32, y: 2 + sin(time * 2) * 4)
                }
                if activity == "celebrate" {
                    Text("✦").foregroundStyle(Color.orange).offset(x: -69, y: -52 + sin(time * 5) * 5)
                    Text("✧").foregroundStyle(lavender).offset(x: 68, y: -70 - sin(time * 5) * 5)
                }
            }
            .scaleEffect(x: 1, y: 1 + breath * 0.008, anchor: .bottom)
            .offset(y: activity == "celebrate" ? -abs(sin(time * 5)) * 9 : breath * 1.2)
        }
        .frame(width: 210, height: 205)
    }
}

private struct Smile: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: 0))
        p.addQuadCurve(to: CGPoint(x: rect.width, y: 0), control: CGPoint(x: rect.midX, y: rect.height))
        return p
    }
}
