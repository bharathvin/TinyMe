import Foundation

/// A wordless, breath-driven toy whistle. The score supplies pitch gestures rather than phonemes.
/// Each little puff has a soft noisy attack, rounded core, and a quieter release.
struct LittleVoice {
    let onset, length, start, peak, end, gain: Double
    let muted, laughing: Bool
    let accent: Int

    func mix(into mix: inout [Double], rate: Int) {
        let offset = Int(onset * Double(rate))
        let count = Int(length * Double(rate))
        let twoPi = 2 * Double.pi
        let dt = 1 / Double(rate)
        let turn = laughing ? 0.31 : (muted ? 0.39 : 0.51)
        let airLevel = muted ? 0.08 : (laughing ? 0.34 : 0.18)
        let attack = min(length * 0.32, muted ? 0.074 : 0.039)
        let release = min(length * 0.57, muted ? 0.22 : 0.14)
        var noise = UInt32(517 + 17 * accent)
        var phase = 0.0, low = 0.0, fast = 0.0, flutter = 0.0
        let delayA = Int(0.021 * Double(rate)), delayB = Int(0.048 * Double(rate))
        for i in 0..<count {
            let t = Double(i) * dt
            let u = Double(i) / Double(count)
            let sweep = u < turn ? sin(u / turn * .pi * 0.5) : (1 - cos((u - turn) / (1 - turn) * .pi)) * 0.5
            let pitch = u < turn ? start + (peak - start) * sweep : peak + (end - peak) * sweep
            noise = 1664525 &* noise &+ 1013904223
            let air = Double(noise) / Double(UInt32.max) * 2 - 1
            // Filtered air in the underlying pitch and the onset breaks up very regular pulses.
            fast += 0.4 * (air - fast)
            low += 0.11 * (fast - low)
            flutter += 0.004 * (air - flutter)
            let wobble = sin(twoPi * (5.5 * t + 1.6 * t * t) + Double(accent)) * u * 0.016
            phase += twoPi * dt * pitch * (1 + wobble + 0.048 * flutter)
            let opening = sin(min(1, t / attack) * .pi * 0.5)
            let closing = sin(min(1, (length - t) / release) * .pi * 0.5)
            let envelope = opening * opening * closing * closing
            let breath = (fast - low) * airLevel * (0.16 + 1.8 * exp(-t * 29))
            let warmth = 0.5 - 0.5 * cos(twoPi * u)
            let lip = muted ? 0.055 : 0.17 + 0.10 * warmth
            let core = sin(phase + lip * sin(phase + 0.45))
            let overtones = sin(phase * 2 + 0.19) * lip + sin(phase * 3) * lip * 0.31
            let round = sin(phase * 0.5 + 0.09 * sin(phase)) * (muted ? 0.12 : 0.22)
            let puff = (core * 0.70 + overtones + round) * envelope
            let sample = gain * (puff * (1 - 0.23 * u) + breath * opening * closing)
            // Very short reflections soften the edges while keeping successive laughs separate.
            mix[offset + i] += sample
            mix[offset + i + delayA] += sample * 0.067
            mix[offset + i + delayB] += sample * 0.031
        }
    }
}
