import Foundation

public enum SoundStyle: String, Codable, CaseIterable, Identifiable {
    case mochi = "Mochi"
    case dew = "Dewdrop"
    case musicBox = "Music box"
    public var id: String { rawValue }
}

/// Short, locally rendered sounds. Each voice has its own envelope and partials.
/// Frequencies are in Hz, and onset and duration are in seconds.
public enum CompanionSound: CaseIterable {
    case pickup, landing, teary, giggle, chuckle, sleepy, nudge, reward, hello, mew, yip, bun, fox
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
        case .pickup: return [.init(0, 0.18, 380, 760, 685, 0.71), .init(0.16, 0.115, 680, 875, 805, 0.42), .bell(0.21, 1318.51, 0.14)]
        case .landing: return [.init(0, 0.14, 370, 226, 122, 0.78, .pop), .init(0.10, 0.14, 395, 620, 530, 0.5, .pop), .bell(0.13, 1046.5, 0.17)]
        case .teary: return [.init(0, 0.26, 530, 654, 435, 0.58), .init(0.29, 0.36, 456, 535, 323, 0.48), .init(0.65, 0.14, 330, 460, 377, 0.24, .hum)]
        case .giggle: return [.init(0, 0.135, 510, 750, 575, 0.7), .init(0.144, 0.126, 558, 801, 638, 0.59), .init(0.29, 0.18, 540, 685, 428, 0.48), .bell(0.31, 1318.51, 0.12)]
        case .chuckle: return [.init(0, 0.16, 480, 654, 462, 0.56), .init(0.17, 0.195, 540, 780, 592, 0.49), .bell(0.21, 1174.66, 0.1)]
        case .sleepy: return [.init(0, 0.55, 334, 390, 310, 0.48, .hum), .init(0.43, 0.64, 311, 325, 214, 0.38, .hum), .bell(0.12, 659.25, 0.15, length: 0.72), .bell(0.55, 493.88, 0.13, length: 0.78)]
        case .nudge: return [.bell(0, 659.25, 0.54, length: 0.68), .bell(0.145, 987.77, 0.38, length: 0.74), .init(0, 0.22, 292, 341, 325, 0.2, .hum)]
        case .reward: return [.bell(0, 523.25, 0.46), .bell(0.09, 659.25, 0.39), .bell(0.19, 987.77, 0.4, length: 0.56)]
        case .hello: return [.init(0, 0.16, 426, 617, 523, 0.66), .init(0.14, 0.24, 520, 780, 690, 0.56), .bell(0.26, 1046.5, 0.12)]
        case .mew: return [.init(0, 0.13, 422, 546, 609, 0.38, .hum), .init(0.07, 0.38, 515, 815, 425, 0.65)]
        case .yip: return [.init(0, 0.145, 305, 550, 372, 0.74), .init(0.20, 0.19, 367, 666, 445, 0.58)]
        case .bun: return [.init(0, 0.13, 460, 805, 710, 0.56, .pop), .init(0.105, 0.18, 572, 970, 890, 0.36, .pop), .bell(0.18, 1174.66, 0.17)]
        case .fox: return [.init(0, 0.13, 440, 610, 537, 0.5), .init(0.12, 0.24, 480, 855, 666, 0.54), .init(0.355, 0.1, 575, 785, 637, 0.34)]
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
        var seed: UInt32 = 12345
        for n in score {
            let offset = Int(n.onset * rate)
            let count = Int(n.length * rate)
            var phase = 0.0, breath = 0.0
            for i in 0..<count {
                let t = Double(i) / rate, u = Double(i) / Double(count)
                let vibrato = n.voice == .coo ? sin(2 * .pi * 7 * t) * 0.011 : 0
                let curve = u < 0.42 ? n.start + (n.peak - n.start) * sin(u / 0.42 * .pi / 2)
                    : n.peak + (n.end - n.peak) * (1 - cos((u - 0.42) / 0.58 * .pi)) / 2
                let hz: Double
                switch style {
                case .mochi: hz = curve * (1 + vibrato)
                case .dew: hz = curve * 1.12 * (1 - 0.22 * exp(-t * 80))
                case .musicBox: hz = n.voice == .bell ? n.peak : 440 * pow(2, round(12 * log2(n.peak / 440)) / 12)
                }
                phase += 2 * .pi * hz / rate
                seed = 1664525 &* seed &+ 1013904223
                breath = 0.8 * breath + 0.2 * (Double(seed) / Double(UInt32.max) * 2 - 1)
                let body = sin(phase)
                let voice: Double
                if style == .musicBox || (n.voice == .bell && style != .dew) {
                    let chime = body + 0.28 * sin(phase * 2.003) * exp(-9 * t) + 0.12 * sin(phase * 3.98) * exp(-16 * t)
                    let tine = style == .musicBox ? 0.16 * sin(phase * 5.16) * exp(-32 * t) + 0.15 * sin(phase / 2) : 0
                    voice = (chime + tine) * (1 - exp(-260 * t)) * exp(-4.1 * u) * min(1, (1 - u) * 12)
                } else if n.voice == .pop || style == .dew {
                    voice = (body + 0.16 * sin(phase * 2)) * (1 - exp(-340 * t)) * exp(-4.9 * u) * min(1, (1 - u) * 12)
                } else {
                    let bright = n.voice == .hum ? 0.23 : 1.0
                    let vowels = 0.29 * sin(2 * phase) + 0.14 * sin(3 * phase) * (1 - u) + 0.065 * sin(4 * phase)
                    voice = (body * 0.84 + bright * vowels + 0.12 * breath) * pow(sin(.pi * u), 1.35)
                }
                let sample = n.gain * voice
                mix[offset + i] += sample
                mix[offset + i + 1213] += 0.09 * sample
                mix[offset + i + 2551] += 0.045 * sample
            }
        }
        return mix.map { Int16(18_000 * tanh($0)) }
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
