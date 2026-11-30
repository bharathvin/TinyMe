import SwiftUI
import RoutineCore

private let ink = Color(red: 0.30, green: 0.23, blue: 0.28)

/// The character owns a stable window. Bubbles and controls are presented in a separate panel.
struct CompanionView: View {
    @AppStorage("defaultPet") private var defaultPet = "cat"
    @ObservedObject var model: CompanionModel
    @ObservedObject var library: CharacterLibrary
    @Environment(\.accessibilityReduceMotion) var systemReduceMotion

    var body: some View {
        VStack(spacing: 8) {
            Spacer(minLength: 0)
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: model.reduceMotion || systemReduceMotion)) { context in
                if library.hasArtwork {
                    CustomCharacterView(library: library, activity: model.displayActivity,
                        time: context.date.timeIntervalSinceReferenceDate, still: model.reduceMotion || systemReduceMotion)
                } else {
                    DefaultPixelPet(time: model.reduceMotion || systemReduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate,
                            activity: model.displayActivity, dog: defaultPet == "dog")
                }
            }
            .frame(width: 210, height: 205)
            .scaleEffect(model.preferences.characterScale)
            .opacity(model.preferences.opacity)
            .frame(width: 210 * model.preferences.characterScale, height: 205 * model.preferences.characterScale)
            .overlay(DragPad(pressedChanged: { model.pointerDown = $0 }, clicked: {
                model.toggleQuickMenu()
            }, dragBegan: model.beginDragging, dragEnded: model.endDragging))
            .accessibilityLabel("TinyMe companion. Click for quick actions, drag to move.")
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
    }
}
