import Foundation

public enum SoundStyle: String, Codable, CaseIterable, Identifiable {
    case mochi = "Mochi"
    case dew = "Dewdrop"
    case musicBox = "Music box"
    public var id: String { rawValue }
}

public enum GreetingTune: String, Codable, CaseIterable {
    // Keep the saved "signature" selection as the character's default greeting.
    case signature, softHi, woo, pip, trill

    public var title: String {
        switch self {
        case .signature: return "Bouncy Hi!"
        case .softHi: return "Soft Hi!"
        case .woo: return "Woo-ee"
        case .pip: return "Pip-pip"
        case .trill: return "Trill"
        }
    }

    public func cue(for pet: BuiltinNeighbor?) -> CompanionSound {
        if let pet { return .greeting(for: pet) }
        switch self {
        // If a voice asset cannot be opened, the original wordless hello still works.
        case .signature, .softHi, .woo: return .hello
        case .pip: return .pip
        case .trill: return .trill
        }
    }
}

/// Short, locally rendered sounds. Each voice has its own envelope and partials.
/// Frequencies are in Hz, and onset and duration are in seconds.
public enum CompanionSound: CaseIterable {
    case pickup, landing, teary, giggle, chuckle, sleepy, nudge, reward, hello, pip, trill, mew, yip, bun, fox
    public static let rate = 32_000
    private enum Voice { case coo, bell, pop, hum }
    private struct Note {
        let onset, length, start, peak, end, gain: Double
        let voice: Voice
        init(_ onset: Double, _ length: Double, _ start: Double, _ peak: Double, _ end: Double, _ gain: Double, _ voice: Voice = .coo) {
            self.onset = onset; self.length = length; self.start = start; self.peak = peak
            self.end = end; self.gain = gain; self.voice = voice
        }
        static func bell(_ onset: Double, _ pitch: Double, _ gain: Double, length: Double = 0.46) -> Note {
            Note(onset, length, pitch, pitch, pitch, gain, .bell)
        }
    }
    private var notes: [Note] {
        switch self {
        case .pickup: return [.init(0, 0.104, 242, 423, 306, 0.47, .pop), .init(0.036, 0.25, 286, 581, 496, 0.54), .bell(0.15, 880, 0.08, length: 0.38)]
        case .landing: return [.init(0, 0.17, 292, 169, 99, 0.69, .pop), .init(0.116, 0.17, 298, 496, 433, 0.32, .pop), .bell(0.155, 783.99, 0.10)]
        case .teary: return [.init(0, 0.18, 370, 470, 355, 0.36, .hum), .init(0.24, 0.36, 401, 470, 286, 0.42), .init(0.67, 0.13, 321, 375, 277, 0.16, .hum)]
        case .giggle: return [.init(0, 0.125, 438, 629, 472, 0.55), .init(0.135, 0.11, 458, 684, 490, 0.47), .init(0.286, 0.16, 451, 573, 341, 0.36), .bell(0.32, 987.77, 0.08)]
        case .chuckle: return [.init(0, 0.146, 398, 533, 362, 0.48), .init(0.19, 0.201, 427, 676, 439, 0.42), .bell(0.23, 880, 0.08)]
        case .sleepy: return [.init(0, 0.55, 334, 390, 310, 0.48, .hum), .init(0.43, 0.64, 311, 325, 214, 0.38, .hum), .bell(0.12, 659.25, 0.15, length: 0.72), .bell(0.55, 493.88, 0.13, length: 0.78)]
        case .nudge: return [.bell(0, 659.25, 0.54, length: 0.68), .bell(0.145, 987.77, 0.38, length: 0.74), .init(0, 0.22, 292, 341, 325, 0.2, .hum)]
        case .reward: return [.bell(0, 523.25, 0.46), .bell(0.09, 659.25, 0.39), .bell(0.19, 987.77, 0.4, length: 0.56)]
        // A small upbeat coincides with the knee bend. The next call peaks at the top of the hop.
        case .hello: return [.init(0, 0.17, 304, 449, 372, 0.5), .init(0.163, 0.38, 377, 698, 536, 0.65), .bell(0.312, 1046.5, 0.075, length: 0.33)]
        case .pip: return [.init(0, 0.143, 356, 539, 457, 0.58), .init(0.191, 0.213, 446, 659, 588, 0.58), .init(0.196, 0.14, 268, 336, 287, 0.11, .pop)]
        case .trill: return [.init(0, 0.125, 331, 462, 394, 0.37), .init(0.111, 0.126, 431, 595, 544, 0.45), .init(0.232, 0.138, 535, 756, 641, 0.52), .init(0.365, 0.24, 623, 659, 379, 0.39)]
        case .mew: return [.init(0, 0.13, 422, 546, 609, 0.38, .hum), .init(0.07, 0.38, 515, 815, 425, 0.65)]
        case .yip: return [.init(0, 0.145, 305, 550, 372, 0.74), .init(0.20, 0.19, 367, 666, 445, 0.58)]
        case .bun: return [.init(0, 0.13, 460, 805, 710, 0.56, .pop), .init(0.105, 0.18, 572, 970, 890, 0.36, .pop), .bell(0.18, 1174.66, 0.17)]
        case .fox: return [.init(0, 0.13, 440, 610, 537, 0.5), .init(0.12, 0.24, 480, 855, 666, 0.54), .init(0.355, 0.1, 575, 785, 637, 0.34)]
        }
    }

    public var isGreeting: Bool {
        switch self {
        case .hello, .pip, .trill, .mew, .yip, .bun, .fox: return true
        default: return false
        }
    }

    public static func greeting(for neighbor: BuiltinNeighbor) -> Self {
        switch neighbor { case .cat: return .mew; case .dog: return .yip; case .bunny: return .bun; case .fox: return .fox }
    }

    public func samples(style: SoundStyle) -> [Int16] {
        var score = notes
        if style == .musicBox && self == .reward {
            score.append(.bell(0.32, 1318.51, 0.23, length: 0.58))
        }
        let length = score.map { $0.onset + $0.length }.max() ?? 0
        let rate = Double(Self.rate)
        var mix = [Double](repeating: 0, count: Int((length + 0.11) * rate) + 2)
        for (part, n) in score.enumerated() {
            if style == .mochi && (n.voice == .coo || n.voice == .hum) {
                let laugh = self == .giggle || self == .chuckle
                let tone = LittleVoice(onset: n.onset, length: n.length, start: n.start, peak: n.peak,
                    end: n.end, gain: n.gain, muted: n.voice == .hum, laughing: laugh, accent: part)
                tone.mix(into: &mix, rate: Self.rate)
                continue
            }
            let offset = Int(n.onset * rate)
            let count = Int(n.length * rate)
            var phase = 0.0
            for i in 0..<count {
                let t = Double(i) / rate, u = Double(i) / Double(count)
                let curve = u < 0.42 ? n.start + (n.peak - n.start) * sin(u / 0.42 * .pi / 2)
                    : n.peak + (n.end - n.peak) * (1 - cos((u - 0.42) / 0.58 * .pi)) / 2
                let hz: Double
                switch style {
                case .mochi: hz = curve
                case .dew: hz = curve * 1.06 * (1 - 0.34 * exp(-t * 47))
                case .musicBox: hz = n.voice == .bell ? n.peak : 440 * pow(2, round(12 * log2(n.peak / 440)) / 12)
                }
                phase += 2 * .pi * hz / rate
                let body = sin(phase)
                let voice: Double
                if style == .musicBox || (n.voice == .bell && style != .dew) {
                    let chime = body + 0.28 * sin(phase * 2.003) * exp(-9 * t) + 0.12 * sin(phase * 3.98) * exp(-16 * t)
                    let tine = style == .musicBox ? 0.16 * sin(phase * 5.16) * exp(-32 * t) + 0.15 * sin(phase / 2) : 0
                    voice = (chime + tine) * (1 - exp(-260 * t)) * exp(-4.1 * u) * min(1, (1 - u) * 12)
                } else {
                    // A rounded droplet transient with a short, quiet lower resonance.
                    let ring = body + 0.125 * sin(phase * 2.01) * exp(-19 * t)
                    let bodyTone = 0.16 * sin(phase * 0.5) * exp(-11 * t)
                    voice = (ring + bodyTone) * (1 - exp(-315 * t)) * exp(-4.65 * u) * min(1, (1 - u) * 12)
                }
                // Round the first few milliseconds of every pluck, including quiet secondary notes.
                let fadeIn = 0.5 - 0.5 * cos(.pi * min(1, t / 0.0035))
                let sample = n.gain * voice * fadeIn
                mix[offset + i] += sample
                mix[offset + i + 1213] += 0.09 * sample
                mix[offset + i + 2551] += 0.045 * sample
            }
        }
        let body = mix.map { 18_000 * tanh($0) }
        guard isGreeting else { return body.map { Int16($0) } }
        // Match levels across long coos and short pops. Limit gain on already quiet attacks.
        let rms = sqrt(body.reduce(0) { $0 + $1 * $1 } / Double(body.count))
        let peak = body.reduce(0) { max($0, abs($1)) }
        let gain = min(1.45, 2_370 / max(1, rms), 14_000 / max(1, peak))
        return body.map { Int16($0 * gain) }
    }

    public func wav(style: SoundStyle) -> Data {
        let pcm = samples(style: style)
        var data = Data()
        func tag(_ value: String) { data.append(contentsOf: value.utf8) }
        func word<T: FixedWidthInteger>(_ value: T) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
        }
        tag("RIFF"); word(UInt32(36 + pcm.count * 2)); tag("WAVEfmt "); word(UInt32(16))
        word(UInt16(1)); word(UInt16(1)); word(UInt32(Self.rate)); word(UInt32(Self.rate * 2))
        word(UInt16(2)); word(UInt16(16)); tag("data"); word(UInt32(pcm.count * 2))
        pcm.withUnsafeBytes { data.append(contentsOf: $0) }
        return data
    }
}
