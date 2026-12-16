import AVFoundation
import RoutineCore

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

    func play(_ cue: Cue, volume: Double, style: SoundStyle, preview: Bool = false) {
        guard volume > 0, preview || Date().timeIntervalSince(lastCue) > 0.1 else { return }
        lastCue = Date()
        let sound: Cue = cue == .giggle && alternate ? .chuckle : cue
        if cue == .giggle { alternate.toggle() }
        let buffer = Self.buffers[style]?[sound] ?? sound.wav(style: style)
        Self.buffers[style, default: [:]][sound] = buffer
        guard let audio = try? AVAudioPlayer(data: buffer) else { return }
        stop()
        player = audio
        audio.volume = Float(min(1, volume))
        audio.play()
    }
}
