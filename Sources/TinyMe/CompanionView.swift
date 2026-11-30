import SwiftUI
import RoutineCore

private let ink = Color(red: 0.30, green: 0.23, blue: 0.28)
private let cream = Color(red: 1, green: 0.97, blue: 0.92)
private let lavender = Color(red: 0.74, green: 0.65, blue: 0.87)

struct CompanionView: View {
    @ObservedObject var model: CompanionModel
    @ObservedObject var library: CharacterLibrary
    @Environment(\.accessibilityReduceMotion) var systemReduceMotion

    var body: some View {
        VStack(spacing: 8) {
            Spacer(minLength: 0)
            if model.dashboard {
                ScrollView { dashboard.padding(.vertical, 8) }.frame(width: 320, height: 300)
            } else if let message = model.visibleMessage {
                reminderBubble(message)
                    .transition(.scale(scale: 0.92, anchor: .bottom).combined(with: .opacity))
            }
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: model.reduceMotion || systemReduceMotion)) { context in
                if library.hasArtwork {
                    CustomCharacterView(library: library, activity: model.displayActivity,
                        time: context.date.timeIntervalSinceReferenceDate, still: model.reduceMotion || systemReduceMotion)
                } else {
                    CozyCharacter(time: model.reduceMotion || systemReduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate,
                                  activity: model.displayActivity, sweater: model.sweater)
                }
            }
            .frame(width: 210, height: 205)
            .scaleEffect(model.preferences.characterScale)
            .opacity(model.preferences.opacity)
            .frame(width: 210 * model.preferences.characterScale, height: 205 * model.preferences.characterScale)
            .overlay(DragPad(clicked: {
                model.react("happy", seconds: 2)
                withAnimation(.easeInOut(duration: 0.2)) { model.dashboard.toggle() }
            }, dragBegan: model.beginDragging, dragEnded: model.endDragging))
            .accessibilityLabel("TinyMe companion. Click for dashboard, drag to move.")
            if model.preferences.showName {
                Text(model.preferences.nickname.isEmpty ? "TINYME" : model.preferences.nickname.uppercased())
                    .font(.system(size: 9, weight: .semibold, design: .rounded)).tracking(3)
                    .foregroundStyle(ink.opacity(0.5)).padding(.bottom, 10)
            }
        }
        .padding(.horizontal, 20)
        .frame(width: 340, height: model.overlayHeight)
        .foregroundStyle(ink)
        .tint(model.preferences.accent.color)
        .animation(model.reduceMotion || systemReduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.8), value: model.visibleMessage)
    }

    private func reminderBubble(_ message: String) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                if let reminder = model.currentReminder {
                    Label("A LITTLE MOMENT FOR YOU", systemImage: reminder.kind.symbol)
                        .font(.system(size: 9, weight: .bold, design: .rounded)).tracking(0.8)
                        .foregroundStyle(Color(red: 0.53, green: 0.40, blue: 0.67))
                }
                Text(message).font(.system(size: model.currentReminder == nil ? 14 : 16, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                if model.currentReminder != nil {
                    if model.waitingCount > 1 {
                        Text("\(model.waitingCount - 1) more waiting").font(.system(size: 10)).foregroundStyle(.secondary)
                    }
                    HStack(spacing: 8) {
                        Button("Done ♡") { model.finishReminder() }.buttonStyle(.borderedProminent)
                        Button("Snooze \(model.preferences.snoozeMinutes) min") { model.snoozeReminder() }.buttonStyle(.bordered)
                    }.font(.system(size: 11)).controlSize(.small)
                    Button("Dismiss") { model.finishReminder(celebrate: false) }.buttonStyle(.plain).font(.system(size: 10)).foregroundStyle(.secondary)
                }
            }
            .padding(17).frame(width: 280)
            .background(cream, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(ink.opacity(0.08)))
            BubbleTail().fill(cream).frame(width: 20, height: 10).offset(y: -1)
        }.shadow(color: ink.opacity(0.10), radius: 9, y: 4)
            .environment(\.colorScheme, .light)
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
            Button { model.openRoutine?() } label: {
                HStack {
                    Label("My daily routine", systemImage: "calendar.badge.clock")
                    Spacer()
                    Image(systemName: "arrow.up.right")
                }.font(.system(size: 13, weight: .semibold))
            }.buttonStyle(.plain)
            Text("\(model.routine.reminders.filter(\.enabled).count) reminders on · edit times & repeat days")
                .font(.system(size: 10)).foregroundStyle(.secondary)
            Divider()
            Button { model.openStudio?() } label: {
                Label("Character Studio", systemImage: "person.crop.square")
            }.buttonStyle(.plain).font(.system(size: 13, weight: .semibold))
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
                Button("Try reminder") { model.demoReminder() }
            }.buttonStyle(.bordered)
            Divider()
            if !library.hasArtwork { HStack {
                Text("Sweater").font(.caption)
                Spacer()
                ForEach(0..<3) { index in
                    Button { model.sweater = index } label: {
                        Circle().fill([lavender, Color(red: 0.68, green: 0.79, blue: 0.66), Color(red: 0.93, green: 0.68, blue: 0.62)][index])
                            .frame(width: 18, height: 18)
                            .overlay(Circle().stroke(ink.opacity(model.sweater == index ? 0.7 : 0), lineWidth: 2))
                    }.buttonStyle(.plain).accessibilityLabel("Sweater color \(index + 1)")
                }
            } }
            Button { model.openSettings?() } label: { Label("Settings", systemImage: "slider.horizontal.3") }
                .buttonStyle(.plain).font(.system(size: 13, weight: .semibold))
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

private struct BubbleTail: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path(); p.move(to: .zero); p.addLine(to: CGPoint(x: rect.maxX, y: 0))
        p.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.maxY), control: CGPoint(x: rect.midX + 3, y: rect.maxY))
        p.addQuadCurve(to: .zero, control: CGPoint(x: rect.midX - 3, y: rect.maxY)); return p
    }
}
