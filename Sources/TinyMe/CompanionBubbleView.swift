import SwiftUI
import RoutineCore

private let bubbleInk = Color(red: 0.30, green: 0.23, blue: 0.28)
private let bubbleCream = Color(red: 1, green: 0.98, blue: 0.94)

struct CompanionBubbleView: View {
    @ObservedObject var model: CompanionModel
    var body: some View {
        VStack(spacing: 0) {
            if model.bubbleSide == .below { tail.rotationEffect(.degrees(180)) }
            if model.dashboard { quickActions }
            else if let message = model.visibleMessage { reminder(message) }
            if model.bubbleSide == .above { tail }
        }
        .padding(10).frame(width: model.bubbleWidth, height: model.bubbleHeight,
                           alignment: model.bubbleSide == .below ? .top : .bottom)
        .foregroundStyle(bubbleInk).tint(model.preferences.accent.color)
        .environment(\.colorScheme, .light)
        .onHover { model.bubbleHovered = $0 }
    }
    private var tail: some View { BubbleTail().fill(bubbleCream).frame(width: 16, height: 8) }

    private var quickActions: some View {
        VStack(spacing: 10) {
            HStack {
                Button { model.openHome?() } label: {
                    HStack(spacing: 5) {
                        Image(nsImage: GardenArt.icon).resizable().frame(width: 21, height: 21)
                        Text("TinyMe").font(.system(size: 14, weight: .bold, design: .rounded))
                        Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold))
                    }
                }.buttonStyle(.plain).accessibilityLabel("Open My companions")
                Spacer()
                Menu {
                    Button("Take a walk now") { model.previewWalk?() }
                        .disabled(model.currentReminder != nil || model.focusEnd != nil || model.reduceMotion || model.isQuiet)
                    Button("Water in 30 minutes") { model.scheduleWater(minutes: 30); model.dashboard = false }
                    Button("Wave hello") { model.dashboard = false; model.act("wave", text: "Hi, you. ♡") }
                    if model.hasFocus { Button("End focus session") { model.stopFocus(); model.dashboard = false } }
                    Button("Hide TinyMe") { model.dashboard = false; model.companionVisible = false; model.visibilityChanged?() }
                } label: { Image(systemName: "ellipsis").font(.system(size: 12, weight: .semibold)) }
                    .menuStyle(.borderlessButton).frame(width: 18).fixedSize().help("More quick actions")
                Button { model.dashboard = false } label: { Image(systemName: "xmark").font(.system(size: 10, weight: .semibold)) }
                    .buttonStyle(.plain).foregroundStyle(.secondary).accessibilityLabel("Close quick actions")
            }
            HStack(spacing: 6) {
                shortcut("Reminders", symbol: "calendar.badge.clock") { model.openRoutine?() }
                shortcut("Studio", symbol: "person.crop.square") { model.dashboard = false; model.openStudio?() }
                shortcut("Settings", symbol: "slider.horizontal.3") { model.openSettings?() }
            }
            Button {
                if !model.hasFocus { model.startFocus() }
                else if model.pausedRemaining != nil { model.resumeFocus(); model.dashboard = false }
                else { model.pauseFocus(); model.dashboard = false }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: model.hasFocus && model.pausedRemaining == nil ? "pause.fill" : "play.fill").font(.system(size: 9))
                    Text(model.hasFocus ? (model.pausedRemaining == nil ? "Pause focus" : "Resume focus") : "Focus together · 25 min")
                    if model.hasFocus { Spacer(); Text(String(format: "%02d:%02d", model.remaining / 60, model.remaining % 60)).monospacedDigit() }
                }.font(.system(size: 11, weight: .medium)).frame(maxWidth: .infinity)
                    .padding(.vertical, 7).padding(.horizontal, 9)
                    .background(model.preferences.accent.color.opacity(0.13), in: RoundedRectangle(cornerRadius: 9))
            }.buttonStyle(.plain)
        }
        .padding(13).frame(width: 264).bubbleSurface()
    }
    private func shortcut(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: symbol).font(.system(size: 15, weight: .medium)).foregroundStyle(model.preferences.accent.color)
                Text(title).font(.system(size: 9, weight: .medium))
            }.frame(maxWidth: .infinity).padding(.vertical, 8)
                .background(.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 11))
        }.buttonStyle(.plain)
    }
    private func reminder(_ message: String) -> some View {
        VStack(spacing: 10) {
            if let reminder = model.currentReminder {
                Label(reminder.due.formatted(date: .omitted, time: .shortened), systemImage: reminder.kind.symbol)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(model.preferences.accent.color)
            }
            Text(message).font(.system(size: model.currentReminder == nil ? 13 : 15, weight: .semibold, design: .rounded))
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if model.currentReminder != nil {
                if model.waitingCount > 1 { Text("\(model.waitingCount - 1) more waiting").font(.system(size: 10)).foregroundStyle(.secondary) }
                HStack(spacing: 8) {
                    Button("Done ♡") { model.finishReminder() }.buttonStyle(SoftButton(fill: model.preferences.accent.color, ink: .white, prominent: true))
                    Button("Snooze \(model.preferences.snoozeMinutes) min") { model.snoozeReminder() }.buttonStyle(SoftButton())
                }.font(.system(size: 11)).controlSize(.small)
                Button("Dismiss") { model.finishReminder(celebrate: false) }.buttonStyle(.plain).font(.system(size: 10)).foregroundStyle(.secondary)
            }
        }.padding(15).frame(width: model.currentReminder == nil ? model.bubbleWidth - 20 : 280).bubbleSurface()
    }
}

private extension View {
    func bubbleSurface() -> some View {
        background(bubbleCream, in: RoundedRectangle(cornerRadius: 19))
            .overlay(RoundedRectangle(cornerRadius: 19).stroke(bubbleInk.opacity(0.08)))
            .shadow(color: bubbleInk.opacity(0.10), radius: 7, y: 3)
    }
}
private struct BubbleTail: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(); path.move(to: .zero); path.addLine(to: CGPoint(x: rect.maxX, y: 0))
        path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.maxY), control: CGPoint(x: rect.midX + 3, y: rect.maxY))
        path.addQuadCurve(to: .zero, control: CGPoint(x: rect.midX - 3, y: rect.maxY)); return path
    }
}
