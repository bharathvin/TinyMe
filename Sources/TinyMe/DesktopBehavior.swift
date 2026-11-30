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
    func sayHey(preview: Bool = false, volume: Double = 0.35, clip: String? = nil) {
        guard preview || (!speaker.isSpeaking && player?.isPlaying != true && Date().timeIntervalSince(lastSpoken) > 90) else { return }
        if preview { speaker.stopSpeaking(at: .immediate); player?.stop() }
        if let clip, let custom = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: clip)) {
            custom.volume = Float(volume); player = custom; custom.play(); lastSpoken = Date(); return
        }
        let utterance = AVSpeechUtterance(string: "Hey!")
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.47; utterance.pitchMultiplier = 1.18; utterance.volume = Float(volume)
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
    private var plan: WanderPlan?
    private var nextStroll = Date().addingTimeInterval(8)
    private let canWalk: () -> Bool
    init(model: CompanionModel, panel: NSPanel, canWalk: @escaping () -> Bool = { true }) {
        self.model = model; self.panel = panel
        self.canWalk = canWalk
        timer = Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect()
            .sink { [weak self] _ in self?.step() }
    }
    func rest(for seconds: Double) {
        plan = nil; model?.locomotionActivity = nil
        nextStroll = Date().addingTimeInterval(seconds)
    }
    private func step() {
        guard let model, let panel else { return }
        let now = Date()
        // Blank overlay margins should not eat clicks intended for the app underneath.
        let pointer = NSEvent.mouseLocation
        let point = NSPoint(x: pointer.x - panel.frame.minX, y: pointer.y - panel.frame.minY)
        let width = 210 * model.preferences.characterScale
        let characterRect = NSRect(x: (340 - width) / 2, y: model.characterBottom,
                                   width: width, height: 205 * model.preferences.characterScale)
        let cardBottom = characterRect.maxY + 8
        let cardRect = NSRect(x: 10, y: cardBottom, width: 320, height: max(0, panel.frame.height - cardBottom))
        let overCard = (model.dashboard || model.visibleMessage != nil) && cardRect.contains(point)
        panel.ignoresMouseEvents = !model.isDragging && !characterRect.contains(point) && !overCard
        guard model.canWander, canWalk(), panel.isVisible, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            plan = nil
            if model.locomotionActivity != nil { model.locomotionActivity = nil }
            nextStroll = max(nextStroll, now.addingTimeInterval(3))
            return
        }
        if let plan {
            panel.setFrameOrigin(NSPoint(x: plan.position(at: now), y: panel.frame.minY))
            if plan.isFinished(at: now) {
                self.plan = nil; model.locomotionActivity = nil
                nextStroll = now.addingTimeInterval(Double.random(in: 9...18))
                if Bool.random() { model.react("curious", seconds: 3) }
            }
            return
        }
        guard now >= nextStroll, let screen = panel.screen ?? NSScreen.main else { return }
        let left = screen.visibleFrame.minX
        let right = max(left, screen.visibleFrame.maxX - panel.frame.width)
        let x = panel.frame.minX
        var target = min(right, max(left, x + (Bool.random() ? 1 : -1) * Double.random(in: 75...155)))
        if abs(target - x) < 30 { target = min(right, max(left, x + (x < (left + right) / 2 ? 110 : -110))) }
        guard abs(target - x) >= 20 else { rest(for: 15); return }
        plan = WanderPlan(startX: x, targetX: target, bounds: left...right, started: now, speed: model.preferences.walkSpeed)
        model.locomotionActivity = target > x ? "walk-right" : "walk-left"
        model.sayHello()
    }
}
