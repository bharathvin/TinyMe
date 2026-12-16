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
        XCTAssertFalse(prefs.interactionSounds || prefs.greetingSound || prefs.chirpGreeting)
        XCTAssertTrue(prefs.hoverGiggles && prefs.reminderChime)
        prefs.chirpGreeting = true
        prefs.hoverGiggles = false
        prefs.reminderChime = false
        prefs.soundStyle = .musicBox
        XCTAssertEqual(try JSONDecoder().decode(CompanionPreferences.self, from: JSONEncoder().encode(prefs)), prefs)
    }
}
