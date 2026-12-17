import XCTest
import AppKit
import AVFoundation
import RoutineCore
@testable import TinyMe

final class ReactionTests: XCTestCase {
    func testOnlyPeopleGetCartoonReactionClips() {
        let voiced: Set<CompanionSound> = [.giggle, .chuckle, .pickup, .teary]
        for tune in GreetingTune.allCases {
            XCTAssertEqual(ReactionSource.companion.voice(for: nil, tune: tune), tune)
            XCTAssertNil(ReactionSource.pet.voice(for: nil, tune: tune))
            for pet in BuiltinNeighbor.allCases {
                XCTAssertNil(ReactionSource.companion.voice(for: pet, tune: tune))
                XCTAssertNil(ReactionSource.pet.voice(for: pet, tune: tune))
            }
            for cue in CompanionSound.allCases {
                XCTAssertNil(cue.reactionURL(voice: nil))
                XCTAssertEqual(cue.reactionURL(voice: tune) != nil, voiced.contains(cue))
            }
        }
    }

    func testVoicePeaksMatchTheDrawingShownOnEachBeat() throws {
        var clips = Set<Data>()
        for tone in [GreetingTune.signature, .softHi] {
            for cue in [CompanionSound.giggle, .chuckle, .pickup, .teary] {
                let url = try XCTUnwrap(cue.reactionURL(voice: tone))
                let data = try Data(contentsOf: url)
                XCTAssertTrue(clips.insert(data).inserted)
                let audio = try AVAudioPlayer(data: data)
                XCTAssertEqual(audio.numberOfChannels, 1)
                XCTAssertEqual(audio.format.sampleRate, Double(CompanionSound.rate))
                let pcm = data.dropFirst(44).withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
                XCTAssertEqual(pcm.first, 0)
                XCTAssertTrue(pcm.suffix(128).allSatisfy { $0 == 0 })
                XCTAssertTrue((4000...16000).contains(pcm.map { abs(Int($0)) }.max() ?? 0))
                let activity: String
                let beats: [(Range<Int>, Int)]
                // Independent 10 ms RMS windows catch timing shifts when the recordings change.
                switch cue {
                case .giggle, .chuckle:
                    activity = "giggle"
                    beats = [(0..<18, 1), (18..<37, 2), (37..<60, 5)]
                case .pickup:
                    activity = "dragged"
                    beats = [(0..<52, 1)]
                case .teary:
                    activity = "teary"
                    beats = [(0..<46, 1), (46..<98, 2), (98..<132, 3)]
                default: return XCTFail("Unexpected cue")
                }
                let window = CompanionSound.rate / 100
                for (range, frame) in beats {
                    XCTAssertLessThanOrEqual(range.upperBound * window, pcm.count)
                    guard range.upperBound * window <= pcm.count else { continue }
                    let power = range.map { i in
                        pcm[(i * window)..<((i + 1) * window)].reduce(0.0) { $0 + Double($1) * Double($1) }
                    }
                    let peak = try XCTUnwrap(power.max())
                    XCTAssertGreaterThan(sqrt(peak / Double(window)), 480)
                    let index = range.lowerBound + (power.firstIndex(of: peak) ?? 0)
                    let time = (Double(index) + 0.5) / 100
                    let motion = try XCTUnwrap(ReactionMotion(activity: activity, elapsed: time))
                    XCTAssertEqual(motion.frame, frame, "\(url.lastPathComponent) at \(time)")
                    XCTAssertGreaterThan(motion.lift, 0)
                }
            }
        }
        XCTAssertEqual(clips.count, 8)
    }

    func testFetchInterruptsAHoverAndCannotGreetUntilPlayEnds() async {
        await MainActor.run {
            let model = CompanionModel()
            var hellos = 0
            var stops = 0
            model.speakGreeting = { _ in hellos += 1 }
            model.stopVoices = { stops += 1 }
            model.hoverHappy = true
            model.patActive = true
            model.pointerOverBall = true
            model.waveHello()
            XCTAssertEqual(hellos, 0)
            model.react("wave")
            model.beginFetch()
            XCTAssertEqual(stops, 1)
            XCTAssertFalse(model.hoverHappy)
            XCTAssertFalse(model.patActive)
            model.pointerOverBall = false
            model.waveHello()
            XCTAssertEqual(hellos, 0)
            XCTAssertEqual(model.displayActivity, "curious")
            model.friendshipPlaying = false
            model.waveHello()
            XCTAssertEqual(hellos, 1)
            XCTAssertEqual(model.displayActivity, "wave")
        }
    }

    func testHighFiveUsesTheOutstretchedHandInMirroredPacks() async {
        await MainActor.run {
            let library = CharacterLibrary(loadSaved: false)
            XCTAssertEqual(library.highFiveHand, HighFive.defaultHand)
            for mirrored in [true, false] {
                let drawing = NSImage(size: NSSize(width: 128, height: 128), flipped: false) { _ in
                    NSColor.black.setFill()
                    NSRect(x: 46, y: 20, width: 36, height: 100).fill()
                    NSRect(x: mirrored ? 99 : 19, y: 95, width: 10, height: 10).fill()
                    return true
                }
                library.frames["wave"] = Array(repeating: drawing, count: 6)
                let hand = library.highFiveHand
                XCTAssertEqual(hand.x > 0, mirrored)
                XCTAssertGreaterThan(hand.y, 40)
                XCTAssertLessThan(hand.y, 55)
            }
        }
    }

    func testLaughSettlesAndTearsRecoverWithoutRestarting() throws {
        let laughs = try [0.02, 0.10, 0.28, 0.47, 0.72, 2.4, 45].map {
            try XCTUnwrap(ReactionMotion(activity: "giggle", elapsed: $0)).frame
        }
        XCTAssertEqual(laughs, [0, 1, 2, 5, 0, 0, 0])
        let tears = try [0.05, 0.32, 0.69, 1.1, 1.5, 2.2, 4.5].map {
            try XCTUnwrap(ReactionMotion(activity: "teary", elapsed: $0)).frame
        }
        XCTAssertEqual(tears, [0, 1, 2, 3, 4, 5, 5])
        for name in ["giggle", "dragged", "teary"] {
            let reduced = try XCTUnwrap(ReactionMotion(activity: name, elapsed: 0.28, still: true))
            XCTAssertEqual(reduced.lift, 0)
            XCTAssertEqual(reduced.tilt, 0)
            XCTAssertEqual(reduced.frame, 0)
        }
    }
}
