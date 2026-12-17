import AppKit
import SwiftUI
import UniformTypeIdentifiers
import RoutineCore

struct CharacterPack: Codable {
    var name: String
    var framesPerSecond: Double
    var animationFrameRates: [String: Double]?
    var oneShotAnimations: [String]?
    var animations: [String: [String]]
    var subject: StudioSubject?
}

@MainActor
final class CharacterLibrary: ObservableObject {
    @Published private(set) var subject: StudioSubject = .person
    @Published var reference: NSImage?
    @Published var frames: [String: [NSImage]] = [:]
    @Published var name = "Your little you"
    @Published var error: String?
    @Published var enabled: Bool {
        didSet { defaults.set(enabled, forKey: "customCharacterEnabled") }
    }
    var hasArtwork: Bool { enabled && hasSavedArtwork }
    /// Read only this user's saved choice. A missing or invalid pack falls back to a built-in pet.
    var activePet: BuiltinNeighbor? {
        guard hasArtwork else { return BuiltinNeighbor.saved(defaults.string(forKey: "defaultPet") ?? "") }
        switch subject {
        case .cat: return .cat
        case .dog: return .dog
        case .person: return nil
        }
    }
    var hasSavedArtwork: Bool { !(frames["idle"] ?? []).isEmpty }
    var missingActions: [CharacterAction] { CharacterAction.allCases.filter { frames[$0.rawValue] == nil } }
    private let files = FileManager.default
    private var speed: Double = 8
    private var speeds: [String: Double] = [:]
    private var oneShots: Set<String> = []
    private let defaults: UserDefaults
    let root: URL

    init(loadSaved: Bool = true, defaults: UserDefaults = .standard, root: URL? = nil) {
        self.defaults = defaults
        self.root = root ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("TinyMe/Character", isDirectory: true)
        enabled = loadSaved && defaults.bool(forKey: "customCharacterEnabled")
        if loadSaved { load() }
    }

    func previewPack(_ url: URL) throws {
        let (manifest, images) = try readPack(url)
        subject = manifest.subject ?? .person
        frames = images; name = manifest.name; speed = manifest.framesPerSecond
        speeds = manifest.animationFrameRates ?? [:]; oneShots = Set(manifest.oneShotAnimations ?? [])
    }

    private func load() {
        reference = NSImage(contentsOf: root.appendingPathComponent("reference.png"))
        if let image = NSImage(contentsOf: root.appendingPathComponent("portrait.png")) {
            frames = ["idle": [image]]
            subject = StudioSubject(rawValue: defaults.string(forKey: "characterSubject") ?? "") ?? .person
            name = defaults.string(forKey: "characterName") ?? "Your little you"
            if defaults.string(forKey: "characterFormat") == "portrait" { return }
        }
        let pack = root.appendingPathComponent("Pack", isDirectory: true)
        if let result = try? readPack(pack) {
            subject = result.0.subject ?? .person
            name = result.0.name; speed = result.0.framesPerSecond; speeds = result.0.animationFrameRates ?? [:]; frames = result.1
            oneShots = Set(result.0.oneShotAnimations ?? [])
        }
    }

    func image(for activity: String, time: Double, still: Bool, stridePhase: Double? = nil) -> NSImage? {
        let key: String = activity == "focus" ? "work" : activity == "giggle" && frames["giggle"] == nil ? "happy" : activity
        let fallback = key == "teary" && frames["dragged"] != nil ? "dragged" : "idle"
        let selected = frames[key] == nil ? fallback : key
        guard let sequence = frames[selected], !sequence.isEmpty else { return nil }
        if selected.hasPrefix("walk-"), let stridePhase, !still {
            return sequence[min(sequence.count - 1, Int(stridePhase * Double(sequence.count)))]
        }
        if selected == "wave" && sequence.count == 6 {
            let motion = GreetingMotion(elapsed: time, still: still)
            return motion.resting ? frames["idle"]?.first : sequence[motion.frame]
        }
        if subject == .person, selected == activity, sequence.count == 6, !still,
           let pose = ReactionMotion(activity: activity, elapsed: time) {
            return sequence[pose.frame]
        }
        if activity == "giggle" {
            return sequence[GiggleLoop.index(count: sequence.count, time: time,
                frameRate: speeds[selected] ?? speed, usingHappyFallback: selected == "happy", still: still)]
        }
        if activity == "dragged", selected == "dragged", sequence.count == 6 {
            return sequence[PickupMotion(elapsed: time, still: still).frame]
        }
        let count = sequence.count
        let elapsedFrames = max(0, time) * (speeds[selected] ?? speed)
        let index = still ? (selected == "wave" ? min(2, count - 1) : 0) : (oneShots.contains(selected) ? min(count - 1, Int(elapsedFrames)) : Int(elapsedFrames.truncatingRemainder(dividingBy: Double(count))))
        return sequence[max(0, index)]
    }

    func chooseReference() { chooseImage(referencePhoto: true) }
    func chooseArtwork() { chooseImage(referencePhoto: false) }

    func installPortrait(_ url: URL, name: String, subject: StudioSubject = .person) throws {
        let data = try Data(contentsOf: url)
        guard let bitmap = NSBitmapImageRep(data: data), bitmap.hasAlpha,
              let image = NSImage(data: data) else { throw ArtworkError.invalidImage }
        try files.createDirectory(at: root, withIntermediateDirectories: true)
        try data.write(to: root.appendingPathComponent("portrait.png"), options: .atomic)
        frames = ["idle": [image]]; speeds = [:]; oneShots = []; self.name = name
        self.subject = subject
        defaults.set(subject.rawValue, forKey: "characterSubject")
        defaults.set(name, forKey: "characterName")
        defaults.set("portrait", forKey: "characterFormat"); enabled = true
    }

    private func chooseImage(referencePhoto: Bool) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = referencePhoto ? [.png, .jpeg, .heic] : [.png]
        panel.message = referencePhoto ? "Choose a clear photo. This saves it locally; OpenAI creation sends the selected reference only after you confirm." : "Choose a transparent PNG character."
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try Data(contentsOf: url)
            guard data.count <= 20 * 1024 * 1024, let bitmap = NSBitmapImageRep(data: data),
                  bitmap.pixelsWide <= 8192, bitmap.pixelsHigh <= 8192,
                  referencePhoto || bitmap.hasAlpha,
                  let png = bitmap.representation(using: .png, properties: [:]),
                  let image = NSImage(data: png) else {
                throw ArtworkError.invalidImage
            }
            try files.createDirectory(at: root, withIntermediateDirectories: true)
            if referencePhoto {
                try png.write(to: root.appendingPathComponent("reference.png"), options: .atomic)
                reference = image
            } else {
                try png.write(to: root.appendingPathComponent("portrait.png"), options: .atomic)
                frames = ["idle": [image]]; name = "Your little you"; speeds = [:]; oneShots = []
                subject = .person
                defaults.set(subject.rawValue, forKey: "characterSubject")
                defaults.set(name, forKey: "characterName")
                defaults.set("portrait", forKey: "characterFormat")
                enabled = true
            }
        } catch { self.error = error.localizedDescription }
    }

    func choosePack() {
        let panel = NSOpenPanel(); panel.canChooseDirectories = true; panel.canChooseFiles = false
        panel.message = "Choose a character folder containing character.json and PNG animation frames."
        guard panel.runModal() == .OK, let source = panel.url else { return }
        do { try installPack(source) } catch { self.error = error.localizedDescription }
    }

    func installPack(_ source: URL) throws {
            let (manifest, loaded) = try readPack(source)
            try files.createDirectory(at: root, withIntermediateDirectories: true)
            let staging = root.appendingPathComponent(UUID().uuidString, isDirectory: true)
            try files.createDirectory(at: staging, withIntermediateDirectories: true)
            defer { try? files.removeItem(at: staging) }
            // Copy only validated frames, not arbitrary files from a selected folder.
            for filename in Set(manifest.animations.values.flatMap { $0 }.compactMap { SpriteFrameAddress($0)?.filename }) {
                try files.copyItem(at: source.appendingPathComponent(filename), to: staging.appendingPathComponent(filename))
            }
            try JSONEncoder().encode(manifest).write(to: staging.appendingPathComponent("character.json"))
            let destination = root.appendingPathComponent("Pack")
            if files.fileExists(atPath: destination.path) {
                _ = try files.replaceItemAt(destination, withItemAt: staging)
            } else { try files.moveItem(at: staging, to: destination) }
            subject = manifest.subject ?? .person
            name = manifest.name; speed = manifest.framesPerSecond; speeds = manifest.animationFrameRates ?? [:]; frames = loaded
            oneShots = Set(manifest.oneShotAnimations ?? [])
            defaults.set("pack", forKey: "characterFormat")
            enabled = true
    }

    func exportCreationBrief() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "TinyMe-character-brief.txt"
        panel.allowedContentTypes = [.plainText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let text = "TINYME PERSONALIZED CHARACTER\n\n" + CharacterAction.styleGuide + "\n\nREQUIRED ACTIONS\n\n" +
            CharacterAction.allCases.map { "\($0.rawValue): \($0.direction)" }.joined(separator: "\n\n") +
            "\n\nCreate the canonical still first, review likeness, then create and inspect every action type before importing the final pack. This brief does not include or upload a photo.\n"
        do { try text.write(to: url, atomically: true, encoding: .utf8) }
        catch { self.error = error.localizedDescription }
    }

    private func readPack(_ directory: URL) throws -> (CharacterPack, [String: [NSImage]]) {
        let manifestData = try Data(contentsOf: directory.appendingPathComponent("character.json"))
        guard manifestData.count < 128_000 else { throw ArtworkError.invalidPack }
        let pack = try JSONDecoder().decode(CharacterPack.self, from: manifestData)
        let tokens = Set(pack.animations.values.flatMap { $0 })
        guard !pack.name.isEmpty, (1...30).contains(pack.framesPerSecond),
              (pack.animationFrameRates ?? [:]).values.allSatisfy({ (1...30).contains($0) }),
              !(pack.animations["idle"] ?? []).isEmpty, tokens.count <= 180,
              pack.animations.values.allSatisfy({ !$0.isEmpty && $0.count <= 60 }) else { throw ArtworkError.invalidPack }
        var bitmaps: [String: NSBitmapImageRep] = [:]
        var decoded: [String: NSImage] = [:]
        var size: CGSize?
        var decodedPixels = 0
        for token in tokens {
            guard let address = SpriteFrameAddress(token) else { throw ArtworkError.invalidPack }
            let filename = address.filename
            let url = directory.appendingPathComponent(filename)
            guard url.resolvingSymlinksInPath().deletingLastPathComponent() == directory.resolvingSymlinksInPath() else { throw ArtworkError.invalidPack }
            let bitmap: NSBitmapImageRep
            if let cached = bitmaps[filename] { bitmap = cached }
            else {
                let data = try Data(contentsOf: url)
                guard data.count <= 8 * 1024 * 1024, let loaded = NSBitmapImageRep(data: data) else { throw ArtworkError.invalidPack }
                bitmap = loaded; bitmaps[filename] = bitmap
                decodedPixels += bitmap.pixelsWide * bitmap.pixelsHigh
            }
            guard bitmap.hasAlpha,
                  bitmap.pixelsWide > 0, bitmap.pixelsHigh > 0,
                  bitmap.pixelsWide <= 2048, bitmap.pixelsHigh <= 2048 else { throw ArtworkError.invalidPack }
            guard decodedPixels <= 32_000_000 else { throw ArtworkError.invalidPack }
            guard bitmap.pixelsWide % address.columns == 0, bitmap.pixelsHigh % address.rows == 0 else { throw ArtworkError.invalidPack }
            let dimensions = CGSize(width: bitmap.pixelsWide / address.columns, height: bitmap.pixelsHigh / address.rows)
            if let size, size != dimensions { throw ArtworkError.invalidPack }
            size = dimensions
            guard let cgImage = bitmap.cgImage?.cropping(to: CGRect(x: CGFloat(address.column) * dimensions.width,
                y: CGFloat(address.row) * dimensions.height, width: dimensions.width, height: dimensions.height)) else { throw ArtworkError.invalidPack }
            let image = NSImage(cgImage: cgImage, size: dimensions); decoded[token] = image
        }
        return (pack, pack.animations.mapValues { $0.compactMap { decoded[$0] } })
    }

    func useOriginal() {
        enabled = false
    }

    func removeReference() {
        do {
            let url = root.appendingPathComponent("reference.png")
            if files.fileExists(atPath: url.path) { try files.removeItem(at: url) }
            reference = nil
        } catch { self.error = error.localizedDescription }
    }
}

private enum ArtworkError: LocalizedError {
    case invalidImage, invalidPack
    var errorDescription: String? {
        switch self {
        case .invalidImage: return "Choose an image smaller than 20 MB and 8192 pixels. Character artwork must be a PNG with an alpha channel."
        case .invalidPack: return "This pack couldn't be loaded. Use matching-size PNG frames with alpha, an idle animation, and a frame rate from 1 to 30. Maximum 180 unique frames and 32 million total pixels."
        }
    }
}

struct CustomCharacterView: View {
    @ObservedObject var library: CharacterLibrary
    let activity: String
    let time: Double
    let still: Bool
    var stridePhase: Double? = nil
    var elapsed: Double? = nil
    @State private var actionStarted = Date().timeIntervalSinceReferenceDate
    var body: some View {
        ZStack {
            let age = max(0, elapsed ?? (time - actionStarted))
            let expression = library.subject == .person && !still ? ReactionMotion(activity: activity, elapsed: age) : nil
            let hello = activity == "wave" ? GreetingMotion(elapsed: age, still: still) : nil
            let loft = hello?.lift ?? 0
            let held = activity == "dragged" ? PickupMotion(elapsed: age, still: still) : nil
            let rest = still || activity == "sleep" ? 0 : sin(time * 1.8) * 0.8
            let offset = held?.drop ?? (hello != nil ? -loft : rest)
            if activity != "dragged" {
                Ellipse().fill(.black.opacity(0.14 - loft * 0.004)).frame(width: 82 - loft, height: 8)
                    .blur(radius: 1.3).offset(y: 81)
            }
            if let image = library.image(for: activity, time: age, still: still, stridePhase: stridePhase) {
                Image(nsImage: image).interpolation(library.name.contains("Pocket Pixels") ? .none : .high).resizable().scaledToFit()
                    .frame(width: 170, height: 190)
                    .rotationEffect(.degrees(hello?.tilt ?? expression?.tilt ?? 0), anchor: UnitPoint(x: 0.55, y: 0.92))
                    .rotationEffect(.degrees(held?.tilt ?? 0), anchor: .top)
                    .offset(y: offset - (expression?.lift ?? 0))
            }
        }.frame(width: 210, height: 205)
            .onChange(of: activity) { _ in actionStarted = Date().timeIntervalSinceReferenceDate }
    }
}
