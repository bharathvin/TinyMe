import AppKit
import AVFoundation
import Combine
import RoutineCore
import UniformTypeIdentifiers

@MainActor
final class GreetingVoice {
    private let speaker = AVSpeechSynthesizer()
    private var lastSpoken = Date.distantPast
    private var player: AVAudioPlayer?
    func stop() {
        if speaker.isSpeaking { speaker.stopSpeaking(at: .immediate) }
        player?.stop()
        player = nil
    }
    func sayHey(preview: Bool = false, volume: Double = 0.35, clip: String? = nil) {
        guard preview || (!speaker.isSpeaking && player?.isPlaying != true && Date().timeIntervalSince(lastSpoken) > 1.5) else { return }
        if preview { speaker.stopSpeaking(at: .immediate); player?.stop() }
        if let clip, let custom = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: clip)) {
            custom.volume = Float(volume); player = custom; custom.play(); lastSpoken = Date(); return
        }
        let utterance = AVSpeechUtterance(string: "Hey!")
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.48; utterance.pitchMultiplier = 1.31; utterance.volume = Float(volume * 0.82)
        speaker.speak(utterance)
        lastSpoken = Date()
    }
    func chooseClip() throws -> String? {
        let panel = NSOpenPanel(); panel.allowedContentTypes = [.audio]
        panel.message = "Choose a short greeting: MP3, WAV, M4A, AIFF or CAF, up to 3 MB and 10 seconds."
        guard panel.runModal() == .OK, let source = panel.url else { return nil }
        guard ["mp3", "wav", "m4a", "aif", "aiff", "caf"].contains(source.pathExtension.lowercased()),
              (try source.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) <= 3 * 1024 * 1024 else {
            throw NSError(domain: "TinyMe", code: 1, userInfo: [NSLocalizedDescriptionKey: "Choose a supported audio file smaller than 3 MB."])
        }
        let audio = try AVAudioPlayer(contentsOf: source)
        guard audio.duration <= 10 else { throw NSError(domain: "TinyMe", code: 2, userInfo: [NSLocalizedDescriptionKey: "Choose a greeting shorter than 10 seconds."]) }
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("TinyMe/Sounds")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let destination = root.appendingPathComponent(UUID().uuidString + "." + source.pathExtension)
        try FileManager.default.copyItem(at: source, to: destination)
        return destination.path
    }
}

@MainActor
final class DesktopWanderer {
    private weak var model: CompanionModel?
    private weak var panel: NSPanel?
    private var timer: AnyCancellable?
    private var schedule = IdleBehaviorSchedule(now: Date())
    private var anchorX: Double
    private let canWalk: () -> Bool
    private let playfulActions: () -> [String]
    private var lastPlayful: String?
    private var sessionActive = true
    private var petting = PettingGesture()
    private var hoverSmile = HoverSmile()
    private var previewActive = false
    private var previewStarts: Date?
    init(model: CompanionModel, panel: NSPanel, canWalk: @escaping () -> Bool = { true },
         playfulActions: @escaping () -> [String] = { ["curious", "happy"] }) {
        self.model = model; self.panel = panel; anchorX = panel.frame.minX
        self.canWalk = canWalk; self.playfulActions = playfulActions
        timer = Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect()
            .sink { [weak self] _ in self?.step() }
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .receive(on: RunLoop.main).sink { [weak self] _ in self?.rest(for: 30) }.store(in: &wakeObservers)
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.sessionDidBecomeActiveNotification)
            .receive(on: RunLoop.main).sink { [weak self] _ in self?.sessionActive = true; self?.rest(for: 30) }.store(in: &wakeObservers)
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.sessionDidResignActiveNotification)
            .receive(on: RunLoop.main).sink { [weak self] _ in self?.sessionActive = false; self?.rest(for: 30) }.store(in: &wakeObservers)
    }
    private var wakeObservers = Set<AnyCancellable>()
    func rest(for seconds: Double, reanchor: Bool = false) {
        if model?.walkPlan != nil { model?.walkPlan = nil }
        previewActive = false; previewStarts = nil
        if reanchor, let panel { anchorX = panel.frame.minX }
        schedule.rest(at: Date(), for: seconds)
    }
    func previewStroll() {
        guard let model, let panel, panel.isVisible, canWalk(), !model.reduceMotion, !model.isQuiet,
              model.currentReminder == nil, model.focusEnd == nil,
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        model.reactionActivity = nil
        previewStarts = Date().addingTimeInterval(0.6)
        schedule.rest(at: Date(), for: 90)
    }
    private func step() {
        guard let model, let panel else { return }
        let now = Date()
        // Poll only the pointer location; no keyboard or app-content monitoring.
        let pointer = NSEvent.mouseLocation
        let point = NSPoint(x: pointer.x - panel.frame.minX, y: pointer.y - panel.frame.minY)
        let width = 210 * model.preferences.characterScale
        let characterRect = NSRect(x: (340 - width) / 2, y: model.characterBottom,
                                   width: width, height: 205 * model.preferences.characterScale)
        panel.ignoresMouseEvents = !model.isDragging && !model.pointerDown && !characterRect.contains(point)
        let petArea = characterRect.insetBy(dx: width * 0.18, dy: 205 * model.preferences.characterScale * 0.12)
        let hover = hoverSmile.update(at: now, inside: petArea.contains(point), eligible:
            sessionActive && panel.isVisible && !model.pointerDown && !model.isDragging && !model.isFalling &&
            !model.dashboard && !model.isQuiet && model.currentReminder == nil && model.focusEnd == nil &&
            model.activity == "idle" && model.reactionActivity == nil && !model.friendshipPlaying)
        if model.hoverHappy != hover {
            if hover { model.hoverStarted = now }
            else { model.hoverSound?(false) }
            model.hoverHappy = hover
        }
        if hoverSmile.shouldPlaySound && model.preferences.hoverGiggles { model.hoverSound?(true) }
        if petting.sample(x: pointer.x, y: pointer.y, at: now,
                          eligible: !hover && model.preferences.petting && !model.pointerDown && !model.isDragging && !model.isFalling &&
                            !model.dashboard && !model.controlsOpen && !model.isQuiet && model.currentReminder == nil &&
                            model.focusEnd == nil && model.reactionActivity == nil && model.activity == "idle" &&
                            petArea.contains(point) && sessionActive && panel.isVisible) {
            model.petted()
        }
        let nearby = characterRect.insetBy(dx: -65, dy: -45).contains(point)
        let previewAllowed = !model.pointerDown && !model.isDragging && !model.reduceMotion && !model.isQuiet && model.currentReminder == nil && model.focusEnd == nil
        if let starts = previewStarts, now >= starts {
            previewStarts = nil
            if previewAllowed { previewActive = startStroll(model: model, panel: panel, now: now) }
        }
        let eligible = previewActive ? previewAllowed : (model.canBePlayful && !nearby)
        guard sessionActive, eligible, panel.isVisible, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            if model.walkPlan != nil { model.walkPlan = nil }
            previewActive = false
            schedule.rest(at: now, for: nearby ? 20 : 12)
            return
        }
        if let plan = model.walkPlan {
            guard (model.wandering || previewActive) && canWalk() else { rest(for: 20); return }
            // Deliberately horizontal: bubbles and playful poses never change the desktop height.
            panel.setFrameOrigin(NSPoint(x: plan.position(at: now), y: panel.frame.minY))
            if plan.isFinished(at: now) {
                model.walkPlan = nil
                previewActive = false
                schedule.finishedStroll(at: now)
                if model.preferences.walkLength == .long { schedule.rest(at: now, for: Double.random(in: 45...85)) }

            }
            return
        }
        let actions = model.preferences.playfulMoments ? playfulActions() : []
        guard let event = schedule.next(at: now, strolling: model.wandering && canWalk(), playful: !actions.isEmpty,
                                        strollDelay: Double.random(in: 50...100), playfulDelay: Double.random(in: 120...210)) else { return }
        switch event {
        case .playful:
            let fresh = actions.filter { $0 != lastPlayful }
            guard let action = (fresh.isEmpty ? actions : fresh).randomElement() else { return }
            lastPlayful = action
            model.react(action, seconds: action == "stretch" ? 2.5 : 1.8)
        case .stroll:
            _ = startStroll(model: model, panel: panel, now: now)
        }
    }
    @discardableResult private func startStroll(model: CompanionModel, panel: NSPanel, now: Date) -> Bool {
        guard let screen = panel.screen ?? NSScreen.main else { return false }
        let screenBounds = Double(screen.visibleFrame.minX)...Double(max(screen.visibleFrame.minX, screen.visibleFrame.maxX - panel.frame.width))
        let bounds = RoamingArea.bounds(anchor: anchorX, screen: screenBounds, length: model.preferences.walkLength)
        let x = Double(panel.frame.minX)
        if !bounds.contains(x) { anchorX = min(screenBounds.upperBound, max(screenBounds.lowerBound, x)); rest(for: 20); return false }
        let distance = model.preferences.walkLength == .long ? Double.random(in: 320...620) : Double.random(in: 55...115)
        let target = RoamingArea.target(from: x, bounds: bounds, distance: distance, preferRight: Bool.random())
        guard abs(target - x) >= 20 else { return false }
        model.walkPlan = WanderPlan(startX: x, targetX: target, bounds: bounds, started: now, speed: model.preferences.walkSpeed)
        return true
    }
}
