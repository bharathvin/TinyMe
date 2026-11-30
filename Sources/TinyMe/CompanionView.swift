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
            } else if let message = model.message {
                VStack(spacing: 8) {
                    Text(message).font(.system(size: 13, weight: .medium, design: .rounded))
                        .multilineTextAlignment(.center)
                    if model.currentReminder != nil {
                        if model.waitingCount > 1 {
                            Text("\(model.waitingCount - 1) more little reminders waiting").font(.system(size: 10)).foregroundStyle(.secondary)
                        }
                        HStack {
                            Button("Done ♡") { model.finishReminder() }
                            Button("Snooze 10 min") { model.snoozeReminder() }
                        }.font(.system(size: 11))
                        Button("Dismiss") { model.finishReminder(celebrate: false) }.buttonStyle(.plain).font(.system(size: 10)).foregroundStyle(.secondary)
                    }
                }
                .padding(14).frame(maxWidth: 264)
                .background(cream, in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(ink.opacity(0.1)))
                .shadow(color: ink.opacity(0.08), radius: 8, y: 3)
            }
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: model.reduceMotion || systemReduceMotion)) { context in
                if library.hasArtwork {
                    CustomCharacterView(library: library, activity: model.activity,
                        time: context.date.timeIntervalSinceReferenceDate, still: model.reduceMotion || systemReduceMotion)
                } else {
                    CozyCharacter(time: model.reduceMotion || systemReduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate,
                                  activity: model.activity, sweater: model.sweater)
                }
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
                Button("Try now") { model.preview(.water) }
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
