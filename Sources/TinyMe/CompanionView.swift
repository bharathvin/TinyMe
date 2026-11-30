import SwiftUI
import RoutineCore

private let ink = Color(red: 0.30, green: 0.23, blue: 0.28)

/// The character owns a stable window. Bubbles and controls are presented in a separate panel.
struct CompanionView: View {
    @AppStorage("defaultPet") private var defaultPet = "cat"
    @ObservedObject var model: CompanionModel
    @ObservedObject var library: CharacterLibrary
    @Environment(\.accessibilityReduceMotion) var systemReduceMotion

    private var displayName: String {
        if !library.hasArtwork && model.preferences.nickname == "TinyMe" { return BuiltinNeighbor.saved(defaultPet).name }
        return model.preferences.nickname.isEmpty ? "TinyMe" : model.preferences.nickname
    }
    var body: some View {
        VStack(spacing: 8) {
            Spacer(minLength: 0)
            if model.preferences.showName {
                Text(displayName.uppercased())
                    .font(.system(size: 9, weight: .semibold, design: .rounded)).tracking(3)
                    .foregroundStyle(ink.opacity(0.5)).padding(.top, 6)
            }
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: model.reduceMotion || systemReduceMotion)) { context in
                let still = model.reduceMotion || systemReduceMotion
                let age = max(0, context.date.timeIntervalSince(model.hoverHappy && model.reactionActivity == nil ? model.hoverStarted : model.reactionStarted))
                let bounce = model.reactionActivity == "landing" && !still ? sin(age * 22) * exp(-age * 7) : 0
                let tickle = model.displayActivity == "happy" && !still ? sin(age * 16) * exp(-age * 1.2) : 0
                let giggle = model.displayActivity == "giggle" && !still ? sin(age * 11) : 0
                ZStack {
                    Group {
                        if library.hasArtwork {
                            CustomCharacterView(library: library, activity: model.displayActivity,
                                time: context.date.timeIntervalSinceReferenceDate, still: still)
                        } else {
                            DefaultPixelPet(time: still ? 0 : context.date.timeIntervalSinceReferenceDate,
                                activity: model.displayActivity, dog: defaultPet == "dog", neighbor: BuiltinNeighbor.saved(defaultPet))
                        }
                    }
                    .scaleEffect(x: 1 + bounce * 0.09, y: 1 - bounce * 0.10, anchor: .bottom)
                    .rotationEffect(.degrees(!still && model.isDragging ? sin(age * 7) * 3 : !still && model.displayActivity == "wave" ? sin(age * 7) * 2 : tickle * 3 + giggle * 1.2))
                    .offset(y: !still && model.displayActivity == "wave" ? -abs(sin(age * 8)) * 2.5 : 0)
                    InteractionEffects(activity: model.displayActivity, age: still ? 0.3 : age, still: still,
                        fallbackTears: library.hasArtwork && library.frames["teary"] == nil)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: 210, height: 205)
            .scaleEffect(model.preferences.characterScale)
            .opacity(model.preferences.opacity)
            .frame(width: 210 * model.preferences.characterScale, height: 205 * model.preferences.characterScale)
            .overlay(DragPad(pressedChanged: { model.pointerDown = $0 }, clicked: {
                model.waveHello()
            }, dragBegan: model.beginDragging, dragEnded: model.endDragging, secondaryClicked: { model.toggleQuickMenu() }))
            .accessibilityLabel("TinyMe companion. Click to wave hello, hover for one second to giggle with hearts, right-click for quick actions, drag to pick up.")
            .accessibilityValue(model.displayActivity == "giggle" ? "Giggling with love" : "Ready for company")
        }
        .padding(.horizontal, 20)
        .frame(width: 340, height: model.overlayHeight)
        .onChange(of: model.displayActivity) { activity in
            if activity == "sleep" { model.sleepySound() }
        }
        .foregroundStyle(ink)
        .tint(model.preferences.accent.color)
    }
}
