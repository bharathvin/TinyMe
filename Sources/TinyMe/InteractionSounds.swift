import AVFoundation
import RoutineCore

/// The second pet and neighbor previews have their own identity, regardless of the desktop choice.
enum ReactionSource {
    case companion, pet

    func voice(for activePet: BuiltinNeighbor?, tune: GreetingTune) -> GreetingTune? {
        self == .companion && activePet == nil ? tune : nil
    }
}

extension CompanionSound {
    func bundledURL(greeting: GreetingTune?) -> URL? {
        // Only a person's explicit hello can use a spoken clip. Pets always use their own calls.
        guard self == .hello, let greeting else { return petCallURL }
        let name: String
        switch greeting {
        case .signature: name = "hi-bouncy"
        case .softHi: name = "hi-soft"
        case .woo, .pip, .trill: return nil
        }
        return Bundle.module.url(forResource: name, withExtension: "wav", subdirectory: "StudioResources")
    }

    func reactionURL(voice: GreetingTune?) -> URL? {
        guard let voice else { return nil }
        let name: String
        switch self {
        case .giggle: name = "giggle"
        case .chuckle: name = "chuckle"
        case .pickup: name = "pickup"
        case .teary: name = "teary"
        default: return nil
        }
        let tone = voice == .softHi ? "soft" : "bouncy"
        return Bundle.module.url(forResource: "\(name)-\(tone)", withExtension: "wav", subdirectory: "StudioResources")
    }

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
    private var lastSound: Cue?
    private var alternate = false

    func stop() {
        guard let fading = player else { return }
        player = nil
        fading.setVolume(0, fadeDuration: 0.045)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.055) { fading.stop() }
    }

    func play(_ cue: Cue, volume: Double, style: SoundStyle,
              preview: Bool = false, customClip: String? = nil, greeting: GreetingTune? = nil,
              voice: GreetingTune? = nil) {
        guard volume > 0, preview || player == nil || cue != lastSound || Date().timeIntervalSince(lastCue) > 0.1 else { return }
        if !preview && customClip != nil && player?.isPlaying == true { return }
        lastCue = Date()
        lastSound = cue
        let sound: Cue = cue == .giggle && alternate ? .chuckle : cue
        if cue == .giggle { alternate.toggle() }
        stop()
        if let customClip, let audio = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: customClip)),
           start(audio, volume: volume) { return }
        if let url = sound.reactionURL(voice: voice) ?? sound.bundledURL(greeting: greeting),
           let audio = try? AVAudioPlayer(contentsOf: url),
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
