import AVFoundation

/// Original tiny synthesized vocal-like chirps, generated locally with no recordings or service.
@MainActor final class InteractionSounds {
    enum Cue { case pickup, landing, teary, giggle, sleepy }
    private var player: AVAudioPlayer?
    private var lastCue = Date.distantPast
    func stop() { player?.stop() }
    func play(_ cue: Cue, volume: Double) {
        guard Date().timeIntervalSince(lastCue) > 0.18 else { return }
        lastCue = Date()
        let notes: [(Double, Double, Double)]
        switch cue {
        case .pickup: notes = [(920, 1400, 0.11), (1300, 1120, 0.12)]
        case .landing: notes = [(340, 210, 0.09), (780, 920, 0.12)]
        case .sleepy: notes = [(390, 300, 0.18), (280, 210, 0.20), (210, 185, 0.15)]
        case .giggle: notes = [(760, 1100, 0.07), (890, 1250, 0.08), (780, 1050, 0.07), (1020, 1340, 0.10)]
        case .teary: notes = [(830, 590, 0.18), (720, 430, 0.22), (580, 470, 0.16)]
        }
        let rate = 22050.0
        var samples = [Int16]()
        for (from, to, duration) in notes {
            let count = Int(duration * rate)
            var phase = 0.0
            for index in 0..<count {
                let t = Double(index) / Double(count)
                let frequency = from + (to - from) * t + sin(t * .pi * 8) * 14
                phase += 2 * .pi * frequency / rate
                let envelope = pow(sin(.pi * t), 1.4)
                let tone = sin(phase) * 0.76 + sin(phase * 2) * 0.16 + sin(phase * 3) * 0.08
                samples.append(Int16(tone * envelope * 11000))
            }
            samples += Array(repeating: 0, count: Int(rate * 0.025))
        }
        var data = Data()
        func ascii(_ value: String) { data.append(contentsOf: value.utf8) }
        func number<T: FixedWidthInteger>(_ value: T) { var little = value.littleEndian; withUnsafeBytes(of: &little) { data.append(contentsOf: $0) } }
        ascii("RIFF"); number(UInt32(36 + samples.count * 2)); ascii("WAVEfmt "); number(UInt32(16))
        number(UInt16(1)); number(UInt16(1)); number(UInt32(rate)); number(UInt32(rate * 2)); number(UInt16(2)); number(UInt16(16))
        ascii("data"); number(UInt32(samples.count * 2)); for sample in samples { number(sample) }
        guard let audio = try? AVAudioPlayer(data: data) else { return }
        player?.stop(); player = audio; audio.volume = Float(min(1, max(0, volume))); audio.play()
    }
}
