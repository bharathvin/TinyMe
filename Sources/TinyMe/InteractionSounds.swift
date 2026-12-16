import AVFoundation
import RoutineCore

/// The four original calls stay the same across human greeting and effect style changes.
extension CompanionSound {
    var petCallURL: URL? {
        let name: String
        switch self {
        case .mew: name = "call-kitten"
        case .yip: name = "call-puppy"
        case .bun: name = "call-bunny"
        case .fox: name = "call-fox"
        default: return nil
        }
        return Bundle.module.url(forResource: name, withExtension: "wav", subdirectory: "StudioResources")
    }
}

/// Keep rendered buffers for reuse. A newly triggered sound gently releases the previous one.
@MainActor final class InteractionSounds {
    typealias Cue = CompanionSound
    private static var buffers: [SoundStyle: [Cue: Data]] = [:]
    private var player: AVAudioPlayer?
    private var lastCue = Date.distantPast
    private var alternate = false

    func stop() {
        guard let fading = player else { return }
        player = nil
        fading.setVolume(0, fadeDuration: 0.045)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.055) { fading.stop() }
    }

    func play(_ cue: Cue, volume: Double, style: SoundStyle,
              preview: Bool = false, customClip: String? = nil) {
        guard volume > 0, preview || Date().timeIntervalSince(lastCue) > 0.1 else { return }
        if !preview && customClip != nil && player?.isPlaying == true { return }
        lastCue = Date()
        let sound: Cue = cue == .giggle && alternate ? .chuckle : cue
        if cue == .giggle { alternate.toggle() }
        stop()
        if let customClip, let audio = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: customClip)),
           start(audio, volume: volume) { return }
        if let url = sound.petCallURL, let audio = try? AVAudioPlayer(contentsOf: url),
           start(audio, volume: volume) { return }
        let buffer = Self.buffers[style]?[sound] ?? sound.wav(style: style)
        Self.buffers[style, default: [:]][sound] = buffer
        if let audio = try? AVAudioPlayer(data: buffer) { _ = start(audio, volume: volume) }
    }

    private func start(_ audio: AVAudioPlayer, volume: Double) -> Bool {
        audio.volume = Float(min(1, volume))
        guard audio.play() else { return false }
        player = audio
        return true
    }
}
