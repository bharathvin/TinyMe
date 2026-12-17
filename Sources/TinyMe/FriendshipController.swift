import AppKit
import Combine
import SwiftUI
import RoutineCore

@MainActor final class FriendAppearance: ObservableObject {
    @Published var activity = "idle"
    @Published var dog = true
    @Published var hearts = false
    @Published var patted = false
}

/// The extra pet and ball exist only while Together time is enabled in Settings.
@MainActor final class FriendshipController {
    private weak var model: CompanionModel?
    private weak var owner: NSPanel?
    private weak var library: CharacterLibrary?
    private let stopWalking: () -> Void
    private let appearance = FriendAppearance()
    private let petPanel: NSPanel
    private let ballPanel: NSPanel
    private var timer: AnyCancellable?
    private var game: FetchGame?
    private var screenArea: NSRect = .zero
    private var lastTick = Date()
    private var nextMoment = Date().addingTimeInterval(100)
    private var happyUntil = Date.distantPast
    private var highFivePending = false
    private var tapped = false
    private var momentActivity = "happy"
    private var ballHeld = false
    private var wasOverBall = false
    private var petHeld = false
    private var petDrop: DropPlan?
    private var hoverSmile = HoverSmile()
    private var hoverActive = false
    private var sessionActive = true
    private var observers = Set<AnyCancellable>()
    init(model: CompanionModel, owner: NSPanel, library: CharacterLibrary, stopWalking: @escaping () -> Void) {
        self.model = model; self.owner = owner; self.library = library; self.stopWalking = stopWalking
        petPanel = Self.panel(title: "TinyMe Little Friend", size: NSSize(width: 176, height: 160))
        ballPanel = Self.panel(title: "TinyMe Play Ball", size: NSSize(width: 40, height: 40))
        petPanel.contentView = NSHostingView(rootView: FriendPetView(appearance: appearance, model: model,
            clicked: { [weak self] in self?.waveFriend() },
            began: { [weak self] in self?.pickUpPet() }, ended: { [weak self] in self?.releasePet() }))
        ballPanel.contentView = NSHostingView(rootView: PlayBallView(model: model,
            began: { [weak self] in self?.beginBallDrag() },
            released: { [weak self] point, velocity in self?.throwBall(from: point, velocity: velocity) }))
        timer = Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect().sink { [weak self] _ in self?.step() }
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.sessionDidResignActiveNotification)
            .sink { [weak self] _ in self?.sessionActive = false }.store(in: &observers)
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.sessionDidBecomeActiveNotification)
            .sink { [weak self] _ in self?.sessionActive = true; self?.nextMoment = Date().addingTimeInterval(60) }.store(in: &observers)
    }
    private static func panel(title: String, size: NSSize) -> NSPanel {
        let panel = NSPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.title = title; panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false
        panel.hidesOnDeactivate = false; panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        return panel
    }
    private var motionAllowed: Bool {
        guard let model else { return false }
        return !model.reduceMotion && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }
    private var playAllowed: Bool {
        guard let model else { return false }
        return model.preferences.friendship && model.preferences.sharedPlay && motionAllowed && sessionActive &&
            model.companionVisible && !model.isQuiet && model.focusEnd == nil && model.currentReminder == nil && !model.isDragging && !model.isFalling
    }
    func toss() {
        guard playAllowed, !highFivePending, !petHeld, petDrop == nil, !ballHeld, let game else { return }
        stopWalking()
        let direction = game.bounds.upperBound - game.ballX > 280 ? 1.0 : -1.0
        throwBall(from: NSPoint(x: game.ballX, y: game.floor + 20), velocity: NSPoint(x: direction * 470, y: 510))
    }
    func highFive() {
        guard let model, playAllowed, game?.phase == .resting, !highFivePending, !petHeld,
              petDrop == nil, !ballHeld else { return }
        stopWalking()
        highFivePending = true
        tapped = false
        happyUntil = .distantPast
        appearance.hearts = false
        ballPanel.orderOut(nil)
        model.friendshipPlaying = true
        model.reactionActivity = nil
        model.interactionText = nil
        model.stopVoices?()
        model.friendshipStatus = "Coming over for a tiny high-five…"
    }

    private func stepHighFive(game: inout FetchGame, model: CompanionModel, library: CharacterLibrary,
                              ownerX: Double, now: Date, dt: Double) {
        let home = game.homeX(ownerX: ownerX)
        guard let gesture = model.highFive else {
            let delta = home - game.petX
            game.placePet(at: game.petX + min(abs(delta), dt * 170) * (delta < 0 ? -1 : 1))
            positionPet(x: game.petX)
            if abs(home - game.petX) > 0.5 {
                let walk = delta < 0 ? "walk-left" : "walk-right"
                if appearance.activity != walk { appearance.activity = walk }
                return
            }
            appearance.activity = "high-five"
            model.highFive = HighFive(started: now, ownerX: ownerX, homeX: home,
                scale: model.preferences.characterScale, dog: appearance.dog, hand: library.highFiveHand)
            return
        }
        guard gesture.dog == appearance.dog, gesture.scale == model.preferences.characterScale,
              abs(gesture.ownerX - ownerX) < 1 else {
            positionPet(x: game.petX)
            appearance.activity = "idle"
            cancelGame()
            return
        }
        let age = now.timeIntervalSince(gesture.started)
        let pose = gesture.pose(at: now)
        positionPet(x: pose.petX, lift: pose.petY)
        if !tapped && age >= HighFive.contact && age < HighFive.duration {
            tapped = true
            model.playReaction(.landing)
        }
        guard age >= HighFive.duration else { return }
        model.highFive = nil
        highFivePending = false
        momentActivity = "happy"
        happyUntil = now.addingTimeInterval(1.35)
        nextMoment = now.addingTimeInterval(100)
        appearance.activity = "happy"
        appearance.hearts = true
        model.react("happy", seconds: 1.35)
        model.friendshipStatus = "High five! ♡"
        model.friendshipPlaying = false
    }

    private func waveFriend() {
        guard let model, !ballHeld, !model.friendshipPlaying, !model.pointerOverBall, !petHeld,
              petDrop == nil, game?.phase == .resting, model.currentReminder == nil else { return }
        momentActivity = "wave"; happyUntil = Date().addingTimeInterval(2.4)
        appearance.activity = "wave"; appearance.hearts = false
        if model.voiceAllowed { model.previewSound?(.greeting(for: appearance.dog ? .dog : .cat), model.preferences.soundStyle) }
    }
    private func pickUpPet() {
        cancelGame(); petDrop = nil; petHeld = true; appearance.activity = "dragged"; stopWalking()
        model?.playReaction(.pickup, source: .pet)
    }
    private func releasePet() {
        petHeld = false
        game?.placePet(at: petPanel.frame.midX)
        petDrop = DropPlan(releaseY: petPanel.frame.minY, groundY: screenArea.minY - 26,
            screenHeight: screenArea.height, started: Date())
    }
    private func beginBallDrag() {
        guard playAllowed, !highFivePending else { return }
        cancelGame(); stopWalking(); ballHeld = true
        model?.beginFetch()
        model?.friendshipStatus = "Release the ball to send your friend fetching."
    }
    private func throwBall(from point: NSPoint, velocity: NSPoint) {
        ballHeld = false
        guard playAllowed, var game else { cancelGame(); return }
        let maxY = max(game.floor, screenArea.maxY - 35)
        game.toss(x: point.x, y: min(maxY, max(game.floor, point.y)), velocityX: velocity.x, velocityY: velocity.y)
        self.game = game; happyUntil = .distantPast; appearance.hearts = false
        stopWalking(); highFivePending = false
        model?.beginFetch()
        model?.friendshipStatus = "Off they go! Watch for the return."
    }
    private func cancelGame() {
        if highFivePending {
            model?.highFive = nil
            model?.friendshipStatus = "Ready when you are."
        }
        game?.cancel(); ballHeld = false; highFivePending = false
        if model?.friendshipPlaying == true { model?.friendshipPlaying = false }
    }
    private func step() {
        guard let model, let owner, let library else { return }
        let now = Date(); let dt = min(0.05, max(0, now.timeIntervalSince(lastTick))); lastTick = now
        guard model.preferences.friendship, library.hasArtwork, model.companionVisible, owner.isVisible, sessionActive else {
            model.pointerOverBall = false
            _ = hoverSmile.update(at: now, pointer: .zero, inside: false, eligible: false)
            if hoverActive { model.hoverSound?(false, .pet); hoverActive = false }
            petPanel.orderOut(nil); ballPanel.orderOut(nil); cancelGame(); game = nil; petDrop = nil; petHeld = false
            let message = !model.preferences.friendship ? "Single companion mode." : "Choose a personal character in Character Studio to invite a pet."
            if model.friendshipStatus != message { model.friendshipStatus = message }
            return
        }
        let area = (owner.screen ?? NSScreen.main)?.visibleFrame ?? .zero
        guard area.width > 220 else { return }
        if game == nil || area != screenArea {
            screenArea = area
            game = FetchGame(ownerX: owner.frame.midX, petX: min(area.maxX - 88, owner.frame.midX + 140),
                bounds: (area.minX + 88)...(area.maxX - 88), floor: area.minY + 18, ceiling: area.maxY - 25)
            cancelGame(); nextMoment = now.addingTimeInterval(80)
            model.friendshipStatus = "Two little friends. Drag and throw the ball to play fetch."
        }
        if appearance.dog != (model.preferences.friendPet == "dog") { appearance.dog = model.preferences.friendPet == "dog" }
        for panel in [petPanel, ballPanel] {
            if panel.level != owner.level { panel.level = owner.level }
            if panel.collectionBehavior != owner.collectionBehavior { panel.collectionBehavior = owner.collectionBehavior }
        }
        if !petPanel.isVisible { petPanel.orderFrontRegardless() }
        let pointer = NSEvent.mouseLocation
        let overBall = ballPanel.isVisible && ballPanel.frame.contains(pointer)
        if overBall && !wasOverBall && !ballHeld { ballPanel.orderFrontRegardless() }
        wasOverBall = overBall
        model.pointerOverBall = overBall
        petPanel.ignoresMouseEvents = !petHeld && !petPanel.frame.insetBy(dx: 27, dy: 12).contains(pointer)
        let overPet = petPanel.frame.insetBy(dx: 35, dy: 25).contains(pointer)
        let hover = hoverSmile.update(at: now, pointer: pointer, inside: overPet && !overBall, eligible:
            !petHeld && petDrop == nil && !ballHeld && !highFivePending && !model.isQuiet &&
            !model.dashboard && !model.isDragging && !model.isFalling && model.activity == "idle" &&
            model.focusEnd == nil && model.currentReminder == nil && game?.phase == .resting && now >= happyUntil,
            pats: model.preferences.petting)
        if hoverActive && !hover { model.hoverSound?(false, .pet) }
        hoverActive = hover
        if hoverSmile.shouldPlaySound { model.hoverSound?(true, .pet) }
        if appearance.patted != hoverSmile.isPatted { appearance.patted = hoverSmile.isPatted }
        guard var game else { return }
        if let drop = petDrop {
            ballPanel.orderOut(nil)
            let y = motionAllowed ? drop.position(at: now) : screenArea.minY - 26
            petPanel.setFrameOrigin(NSPoint(x: min(area.maxX - 176, max(area.minX, petPanel.frame.minX)), y: y))
            appearance.activity = "dragged"
            if !motionAllowed || drop.isFinished(at: now) {
                petDrop = nil; momentActivity = drop.isHigh && motionAllowed ? "teary" : "happy"
                happyUntil = now.addingTimeInterval(momentActivity == "teary" ? 3.2 : 1.5)
                appearance.activity = momentActivity; model.playReaction(momentActivity == "teary" ? .teary : .landing, source: .pet)
            }
            return
        }
        if !playAllowed {
            cancelGame(); game.cancel(); ballPanel.orderOut(nil)
            if !petHeld {
                let oldX = game.petX
                let mayFollow = !overPet && motionAllowed && !model.isQuiet && model.focusEnd == nil && model.currentReminder == nil && !model.isDragging && !model.controlsOpen
                if mayFollow {
                    let delta = game.homeX(ownerX: owner.frame.midX) - game.petX
                    game.placePet(at: game.petX + min(abs(delta), dt * 110) * (delta < 0 ? -1 : 1))
                }
                positionPet(x: game.petX)
                let pose = model.activity == "sleep" || model.focusEnd != nil ? "sleep" : now < happyUntil ? momentActivity : hover ? "giggle" : abs(game.petX - oldX) > 0.1 ? (game.petX > oldX ? "walk-right" : "walk-left") : "idle"
                if appearance.activity != pose { appearance.activity = pose }
            }
            self.game = game
            let hearts = hover || (now < happyUntil && momentActivity == "happy")
            if appearance.hearts != hearts { appearance.hearts = hearts }
            return
        }
        if highFivePending {
            stepHighFive(game: &game, model: model, library: library, ownerX: owner.frame.midX, now: now, dt: dt)
            self.game = game
            return
        }
        if !ballHeld && !ballPanel.isVisible { ballPanel.orderFrontRegardless() }
        if petHeld { ballPanel.orderOut(nil); return }
        let previousX = game.petX
        let previousPhase = game.phase
        if !ballHeld { game.step(seconds: dt, ownerX: owner.frame.midX) }
        if game.phase == .resting && now > happyUntil && !ballHeld {
            let home = game.homeX(ownerX: owner.frame.midX)
            let delta = home - game.petX
            if abs(delta) > 6 && !model.controlsOpen && !overPet {
                game.placePet(at: game.petX + min(abs(delta), dt * 110) * (delta < 0 ? -1 : 1))
            }
            if !overPet && !model.hoverHappy && model.preferences.playfulMoments && !model.controlsOpen && !model.dashboard && model.activity == "idle" && model.reactionActivity == nil && now >= nextMoment {
                self.game = game
                if Bool.random() { highFive() }
                else {
                    momentActivity = "curious"; happyUntil = now.addingTimeInterval(3.5)
                    nextMoment = now.addingTimeInterval(120)
                    model.react("stretch", seconds: 3.5)
                    model.friendshipStatus = "A little stretch and a curious copycat."
                }
                return
            }
        }
        self.game = game
        positionPet(x: game.petX)
        if previousPhase != .returning && game.phase == .returning {
            model.friendshipStatus = "Found it! Bringing the ball home."
        }
        if previousPhase != .celebrating && game.phase == .celebrating {
            model.react("happy", seconds: 2); model.playReaction(.landing)
            model.friendshipStatus = "Ball delivered! Good little teammate. ♡"
            nextMoment = now.addingTimeInterval(100)
        }
        let moving = abs(game.petX - previousX) > 0.1
        let activity = now < happyUntil ? momentActivity : game.phase == .celebrating ? "happy" : hover ? "giggle" : moving ? (game.petX > previousX ? "walk-right" : "walk-left") : "idle"
        if appearance.activity != activity { appearance.activity = activity }
        let hearts = hover || (now < happyUntil && momentActivity == "happy") || game.phase == .celebrating
        if appearance.hearts != hearts { appearance.hearts = hearts }
        if !ballHeld {
            let point = NSPoint(x: game.ballX - 20, y: min(area.maxY - 40, game.ballY - 20))
            if hypot(point.x - ballPanel.frame.minX, point.y - ballPanel.frame.minY) > 0.3 { ballPanel.setFrameOrigin(point) }
        }
        let busy = ballHeld || game.phase != .resting
        if model.friendshipPlaying != busy { model.friendshipPlaying = busy }
    }
    private func positionPet(x: Double, lift: Double = 0) {
        let point = NSPoint(x: min(screenArea.maxX - 176, max(screenArea.minX, x - 88)), y: screenArea.minY - 26 + lift)
        if hypot(point.x - petPanel.frame.minX, point.y - petPanel.frame.minY) > 0.3 { petPanel.setFrameOrigin(point) }
    }
}

private struct FriendPetView: View {
    @ObservedObject var appearance: FriendAppearance
    @State private var reactionStart = Date()
    @ObservedObject var model: CompanionModel
    let clicked: () -> Void
    let began: () -> Void
    let ended: () -> Void
    @Environment(\.accessibilityReduceMotion) var reduced
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: model.reduceMotion || reduced)) { context in
            ZStack {
                if let gesture = model.highFive, !reduced, !model.reduceMotion {
                    HighFivePet(gesture: gesture, pose: gesture.pose(at: context.date))
                } else {
                    DefaultPixelPet(time: model.reduceMotion || reduced ? 0 : context.date.timeIntervalSinceReferenceDate,
                        activity: appearance.activity, dog: appearance.dog).scaleEffect(0.65)
                        .rotationEffect(.degrees(appearance.patted && !reduced && !model.reduceMotion ? sin(context.date.timeIntervalSinceReferenceDate * 16) * 3 : 0))
                    if ["giggle", "wave", "dragged", "landing", "happy"].contains(appearance.activity) {
                        InteractionEffects(activity: appearance.activity, age: max(0, context.date.timeIntervalSince(reactionStart)),
                            still: model.reduceMotion || reduced, fallbackTears: false).scaleEffect(0.65)
                    } else if appearance.hearts {
                        Image(systemName: "heart.fill").font(.system(size: 13)).foregroundStyle(.pink.opacity(0.75)).offset(y: -60)
                    }
                }
            }.frame(width: 176, height: 160)
        }.opacity(model.preferences.opacity)
        .onChange(of: appearance.activity) { activity in
            reactionStart = Date()
            if activity == "sleep" { model.sleepySound() }
        }
        .overlay(DragPad(pressedChanged: { _ in }, clicked: clicked, dragBegan: began, dragEnded: ended))
        .accessibilityLabel("TinyMe friend. Click to wave, move the pointer over me for a second to giggle, drag to pick up.")
        .accessibilityValue(appearance.activity == "giggle" ? "Giggling with love" : "Ready for company")
    }
}
private struct PlayBallView: View {
    @ObservedObject var model: CompanionModel
    let began: () -> Void
    let released: (NSPoint, NSPoint) -> Void
    var body: some View {
        PocketProp.ball.view(time: 0)
            .frame(width: 40, height: 40).shadow(color: .black.opacity(0.12), radius: 2, y: 2)
            .overlay(BallThrowPad(began: began, released: released))
        .accessibilityLabel("Play ball. Drag and release to throw for your little friend.")
    }
}
private struct BallThrowPad: NSViewRepresentable {
    let began: () -> Void
    let released: (NSPoint, NSPoint) -> Void
    func makeNSView(context: Context) -> Pad { let view = Pad(); view.began = began; view.released = released; return view }
    func updateNSView(_ view: Pad, context: Context) { view.began = began; view.released = released }
    final class Pad: NSView {
        var began: (() -> Void)?
        var released: ((NSPoint, NSPoint) -> Void)?
        private var previous: NSPoint?
        private var previousTime = 0.0
        private var velocity = NSPoint.zero
        override func mouseDown(with event: NSEvent) { previous = NSEvent.mouseLocation; previousTime = event.timestamp; velocity = .zero; began?() }
        override func mouseDragged(with event: NSEvent) {
            let point = NSEvent.mouseLocation
            let dt = max(0.01, event.timestamp - previousTime)
            if let previous { velocity = NSPoint(x: (point.x - previous.x) / dt, y: (point.y - previous.y) / dt) }
            self.previous = point; previousTime = event.timestamp
            window?.setFrameOrigin(NSPoint(x: point.x - 20, y: point.y - 20))
        }
        override func mouseUp(with event: NSEvent) {
            guard previous != nil else { return }
            let point = NSEvent.mouseLocation
            let freshVelocity = event.timestamp - previousTime < 0.15 ? velocity : .zero
            previous = nil; released?(point, freshVelocity)
        }
        override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
    }
}
