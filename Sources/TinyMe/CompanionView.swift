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
                HStack(spacing: 5) {
                    Image(systemName: library.hasArtwork ? "heart.fill" : "pawprint.fill")
                        .font(.system(size: 9)).foregroundStyle(model.preferences.accent.color)
                    Text(displayName).lineLimit(1).font(.system(size: 11, weight: .bold, design: .rounded))
                }
                .padding(.horizontal, 10).frame(height: 21).background(.white.opacity(0.92), in: Capsule())
                .shadow(color: .black.opacity(0.12), radius: 3, y: 1)
                .opacity(model.hasBubble ? 0 : model.preferences.opacity)
            }
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: model.reduceMotion || systemReduceMotion)) { context in
                let still = model.reduceMotion || systemReduceMotion
                let age = max(0, context.date.timeIntervalSince(model.hoverHappy && model.reactionActivity == nil ? model.hoverStarted : model.reactionStarted))
                let expressionAge = model.hoverHappy && model.reactionActivity == nil
                    ? max(0, context.date.timeIntervalSince(model.laughStarted)) : age
                let stride = still ? nil : model.walkPlan?.stridePhase(at: context.date, scale: model.preferences.characterScale)
                let bounce = model.reactionActivity == "landing" && !still ? sin(age * 22) * exp(-age * 7) : 0
                let tickle = model.displayActivity == "happy" && !still ? sin(age * 16) * exp(-age * 1.2) : 0
                let giggle = model.displayActivity == "giggle" && !still && library.activePet != nil ? sin(age * 11) : 0
                let pat = model.patActive && model.hoverHappy && !still ? sin(age * 16) * 2.5 : 0
                ZStack {
                    Group {
                        if let gesture = model.highFive, !still, !model.isDragging {
                            HighFiveOwner(library: library, gesture: gesture, pose: gesture.pose(at: context.date))
                        } else if library.hasArtwork {
                            CustomCharacterView(library: library, activity: model.displayActivity,
                                time: context.date.timeIntervalSinceReferenceDate, still: still, stridePhase: stride,
                                elapsed: model.reactionActivity != nil || model.hoverHappy ? expressionAge : nil)
                        } else {
                            DefaultPixelPet(time: still ? 0 : context.date.timeIntervalSinceReferenceDate,
                                activity: model.displayActivity, dog: defaultPet == "dog", neighbor: BuiltinNeighbor.saved(defaultPet), stridePhase: stride)
                        }
                    }
                    .id(model.displayActivity == "wave" ? model.reactionStarted : .distantPast)
                    .scaleEffect(x: 1 + bounce * 0.09, y: 1 - bounce * 0.10, anchor: .bottom)
                    .rotationEffect(.degrees(tickle * 3 + giggle * 1.2 + pat))
                    if model.highFive == nil {
                        InteractionEffects(activity: model.displayActivity, age: still ? 0.3 : age, still: still,
                            fallbackTears: library.hasArtwork && library.frames["teary"] == nil)
                            .allowsHitTesting(false)
                    }
                }
            }
            .frame(width: 210, height: 205)
            .scaleEffect(model.preferences.characterScale)
            .opacity(model.preferences.opacity)
            .frame(width: 210 * model.preferences.characterScale, height: 205 * model.preferences.characterScale)
            .overlay(DragPad(pressedChanged: { model.pointerDown = $0 }, clicked: {
                model.waveHello()
            }, dragBegan: model.beginDragging, dragEnded: model.endDragging, secondaryClicked: { model.toggleQuickMenu() }))
            .accessibilityLabel("TinyMe companion. Click to wave hello, move the pointer over me for one second to giggle with hearts, right-click for quick actions, drag to pick up.")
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
