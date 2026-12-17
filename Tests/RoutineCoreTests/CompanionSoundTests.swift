import AVFoundation
import XCTest
@testable import RoutineCore

final class CompanionSoundTests: XCTestCase {
    func testSoundBankDecodesHasHeadroomAndFadesToSilence() throws {
        var distinct = Set<Data>()
        for style in SoundStyle.allCases {
            for cue in CompanionSound.allCases {
                let wav = cue.wav(style: style)
                let player = try AVAudioPlayer(data: wav)
                let label = "\(style) \(cue)"
                XCTAssertEqual(player.numberOfChannels, 1, label)
                XCTAssertEqual(player.format.sampleRate, Double(CompanionSound.rate), label)
                XCTAssertTrue((0.25...1.5).contains(player.duration), label)
                XCTAssertEqual(wav.count, 44 + Int((player.duration * Double(CompanionSound.rate)).rounded()) * 2, label)
                XCTAssertTrue(distinct.insert(wav).inserted, label)
                let pcm = wav.dropFirst(44)
                let peak = pcm.withUnsafeBytes { raw in
                    raw.bindMemory(to: Int16.self).reduce(0) { max($0, abs(Int($1))) }
                }
                XCTAssertTrue((2500...18000).contains(peak), label)
                XCTAssertTrue(pcm.prefix(2).allSatisfy { $0 == 0 }, label)
                XCTAssertTrue(pcm.suffix(128).allSatisfy { $0 == 0 }, label)
            }
        }
    }

    func testEveryPetGetsADifferentGreeting() {
        let calls = Set(BuiltinNeighbor.allCases.map { CompanionSound.greeting(for: $0) })
        XCTAssertEqual(calls.count, BuiltinNeighbor.allCases.count)
        XCTAssertFalse(calls.contains(.hello))
    }

    func testNewOptionsRespectSavedMutesAndSurviveRelaunch() throws {
        let old = Data(#"{"interactionSounds":false,"greetingSound":false,"volume":0.2,"soundStyle":"retired"}"#.utf8)
        var prefs = try JSONDecoder().decode(CompanionPreferences.self, from: old)
        XCTAssertEqual(prefs.soundStyle, .mochi)
        XCTAssertEqual(prefs.volume, 0.2)
        XCTAssertFalse(prefs.interactionSounds || prefs.greetingSound)
        XCTAssertEqual(prefs.greetingTune, .signature)
        XCTAssertTrue(prefs.hoverGiggles && prefs.reminderChime)
        prefs.greetingTune = .trill
        prefs.hoverGiggles = false
        prefs.reminderChime = false
        prefs.soundStyle = .musicBox
        XCTAssertEqual(try JSONDecoder().decode(CompanionPreferences.self, from: JSONEncoder().encode(prefs)), prefs)
    }

    func testWordlessGreetingLevelsAndCleanAttacks() {
        for style in SoundStyle.allCases {
            for sound in CompanionSound.allCases where sound.isGreeting {
                let samples = sound.samples(style: style).map { Double($0) }
                let rms = sqrt(samples.reduce(0) { $0 + $1 * $1 } / Double(samples.count))
                let peak = samples.reduce(0) { max($0, abs($1)) }
                let label = "\(style) \(sound)"
                XCTAssertTrue((900...2400).contains(rms), label)
                XCTAssertLessThanOrEqual(peak, 14000, label)
                XCTAssertLessThan(samples.prefix(32).map(abs).max() ?? .infinity, 3800, label)
                XCTAssertLessThan(samples.count, CompanionSound.rate, label)
            }
        }
    }

    func testGreetingMelodiesAndOldChirpOption() throws {
        let old = try JSONDecoder().decode(CompanionPreferences.self, from: Data(#"{"chirpGreeting":true}"#.utf8))
        XCTAssertEqual(old.greetingTune, .pip)
        XCTAssertEqual(GreetingTune.signature.cue(for: nil), .hello)
        for pet in BuiltinNeighbor.allCases {
            for tune in GreetingTune.allCases {
                XCTAssertEqual(tune.cue(for: pet), .greeting(for: pet))
            }
        }
        XCTAssertEqual(GreetingTune.pip.cue(for: nil), .pip)
        XCTAssertEqual(GreetingTune.trill.cue(for: nil), .trill)
        XCTAssertEqual(GreetingTune.woo.cue(for: nil), .hello)
        XCTAssertEqual(CompanionPreferences().greetingTune, .signature)
        for tune in GreetingTune.allCases {
            var prefs = CompanionPreferences()
            prefs.greetingTune = tune
            let restored = try JSONDecoder().decode(CompanionPreferences.self, from: JSONEncoder().encode(prefs))
            XCTAssertEqual(restored.greetingTune, tune)
        }
    }

    func testPersonalSoundNeverOverridesPetCalls() throws {
        var prefs = CompanionPreferences()
        prefs.customSoundPath = "my-hello.wav"
        XCTAssertNil(prefs.greetingClip(for: .cat))
        prefs.petSoundPath = "pet-chirp.wav"
        let saved = try JSONDecoder().decode(CompanionPreferences.self, from: JSONEncoder().encode(prefs))
        XCTAssertEqual(saved.greetingClip(for: .fox), "pet-chirp.wav")
        XCTAssertEqual(saved.greetingClip(for: nil), "my-hello.wav")
    }
}
