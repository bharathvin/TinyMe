import XCTest
import AVFoundation
import RoutineCore
@testable import TinyMe

final class CompanionProfileTests: XCTestCase {
    func testFreshMacSeesApricotEvenWhenAnotherUserHasAPortrait() async throws {
        try await MainActor.run {
            let id = UUID().uuidString
            let root = FileManager.default.temporaryDirectory.appendingPathComponent(id)
            let owner = UserDefaults(suiteName: id)!
            let other = UserDefaults(suiteName: id + "-other")!
            defer {
                try? FileManager.default.removeItem(at: root)
                owner.removePersistentDomain(forName: id)
                other.removePersistentDomain(forName: id + "-other")
            }
            let first = root.appendingPathComponent("first")
            let second = root.appendingPathComponent("second")
            let user = CharacterLibrary(defaults: owner, root: first)
            XCTAssertEqual(user.activePet, .cat)
            let image = try XCTUnwrap(Bundle.module.url(forResource: "pixels", withExtension: "png", subdirectory: "StudioResources"))
            try user.installPortrait(image, name: "Private")
            XCTAssertTrue(user.hasArtwork)
            XCTAssertNil(user.activePet)
            let fresh = CharacterLibrary(defaults: other, root: second)
            XCTAssertEqual(fresh.activePet, .cat)
            XCTAssertFalse(fresh.hasSavedArtwork)
            XCTAssertFalse(fresh.enabled)
            XCTAssertNil(fresh.reference)
            XCTAssertNil(fresh.image(for: "idle", time: 0, still: true))
            other.set(true, forKey: "customCharacterEnabled")
            XCTAssertEqual(CharacterLibrary(defaults: other, root: second).activePet, .cat)
            let restored = CharacterLibrary(defaults: owner, root: first)
            XCTAssertTrue(restored.hasArtwork)
            owner.set("fox", forKey: "defaultPet")
            restored.useOriginal()
            XCTAssertEqual(restored.activePet, .fox)
            XCTAssertTrue(restored.hasSavedArtwork)
            try restored.installPortrait(image, name: "My puppy", subject: .dog)
            XCTAssertEqual(CharacterLibrary(defaults: owner, root: first).activePet, .dog)
        }
    }

    func testOldPacksStillLoadAndNewPetPacksKeepTheirSpecies() async throws {
        try await MainActor.run {
            let id = UUID().uuidString
            let root = FileManager.default.temporaryDirectory.appendingPathComponent(id)
            let defaults = UserDefaults(suiteName: id)!
            defer {
                try? FileManager.default.removeItem(at: root)
                defaults.removePersistentDomain(forName: id)
            }
            let pack = root.appendingPathComponent("Pack")
            try FileManager.default.createDirectory(at: pack, withIntermediateDirectories: true)
            let image = try XCTUnwrap(Bundle.module.url(forResource: "pixels", withExtension: "png", subdirectory: "StudioResources"))
            try FileManager.default.copyItem(at: image, to: pack.appendingPathComponent("idle.png"))
            defaults.set(true, forKey: "customCharacterEnabled")
            var manifest = CharacterPack(name: "Example", framesPerSecond: 4, animations: ["idle": ["idle.png"]])
            let file = pack.appendingPathComponent("character.json")
            try JSONEncoder().encode(manifest).write(to: file)
            let original = CharacterLibrary(defaults: defaults, root: root)
            XCTAssertTrue(original.hasArtwork)
            XCTAssertNil(original.activePet)
            manifest.subject = .cat
            try JSONEncoder().encode(manifest).write(to: file)
            let cat = CharacterLibrary(defaults: defaults, root: root)
            XCTAssertTrue(cat.hasArtwork)
            XCTAssertEqual(cat.activePet, .cat)
        }
    }

    func testOriginalPetCallsLoadAndNeverPlayForPeople() throws {
        var sounds = Set<Data>()
        for pet in BuiltinNeighbor.allCases {
            let url = try XCTUnwrap(CompanionSound.greeting(for: pet).petCallURL)
            for tune in GreetingTune.allCases {
                XCTAssertEqual(tune.cue(for: pet).bundledURL(greeting: tune), url)
            }
            let data = try Data(contentsOf: url)
            XCTAssertTrue(sounds.insert(data).inserted)
            let player = try AVAudioPlayer(data: data)
            XCTAssertEqual(player.numberOfChannels, 1)
            XCTAssertEqual(player.format.sampleRate, Double(CompanionSound.rate))
            XCTAssertTrue((0.2...0.9).contains(player.duration))
            let peak = data.dropFirst(44).withUnsafeBytes { raw in
                raw.bindMemory(to: Int16.self).reduce(0) { max($0, abs(Int($1))) }
            }
            XCTAssertTrue((2500...16000).contains(peak))
        }
        for tune in GreetingTune.allCases { XCTAssertNil(tune.cue(for: nil).petCallURL) }
    }

    func testCharacterGreetingsUseDistinctLocalVoicesAndLeaveTunesAlone() throws {
        var clips = Set<Data>()
        for tune in GreetingTune.allCases {
            let url = tune.cue(for: nil).bundledURL(greeting: tune)
            guard tune == .signature || tune == .softHi else {
                XCTAssertNil(url)
                continue
            }
            let bytes = try Data(contentsOf: XCTUnwrap(url))
            XCTAssertTrue(clips.insert(bytes).inserted)
            let player = try AVAudioPlayer(data: bytes)
            XCTAssertEqual(player.numberOfChannels, 1)
            XCTAssertEqual(player.format.sampleRate, Double(CompanionSound.rate))
            XCTAssertTrue((0.35...0.65).contains(player.duration))
            let samples = bytes.dropFirst(44).withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
            XCTAssertTrue((6500...16000).contains(samples.map { abs(Int($0)) }.max() ?? 0))
            XCTAssertEqual(samples.first, 0)
            XCTAssertTrue(samples.suffix(128).allSatisfy { $0 == 0 })
        }
        XCTAssertEqual(clips.count, 2)
        XCTAssertNil(CompanionSound.hello.bundledURL(greeting: nil))
        for cue in CompanionSound.allCases where !cue.isGreeting {
            XCTAssertNil(cue.bundledURL(greeting: .signature))
        }
    }
}
