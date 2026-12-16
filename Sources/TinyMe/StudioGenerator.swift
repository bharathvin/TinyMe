import AppKit
import SwiftUI
import Vision
import CoreImage
import ImageIO
import RoutineCore

/// Provider choice is explicit. Cloud jobs send only the selected reference and prompt to OpenAI.
@MainActor final class StudioGenerator: ObservableObject {
    @Published var provider = GenerationProvider(rawValue: UserDefaults.standard.string(forKey: "studioProvider") ?? "") ?? .openAI {
        didSet { UserDefaults.standard.set(provider.rawValue, forKey: "studioProvider") }
    }
    @Published var openAIModel = OpenAIImageModel(rawValue: UserDefaults.standard.string(forKey: "studioOpenAIModel") ?? "") ?? .sunburst {
        didSet { UserDefaults.standard.set(openAIModel.rawValue, forKey: "studioOpenAIModel"); accessStatus = "Check access for this model before creating." }
    }
    @Published var hasAPIKey = false
    @Published var checkingAccess = false
    @Published var accessStatus = "Add your API key to get started."
    @Published var draftEngineName = "Local engine"
    @Published var packEngineName = "Local engine"
    var canGenerate: Bool { provider == .openAI ? hasAPIKey : (ready && supported) }
    private static let cloudSession: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil; configuration.urlCredentialStorage = nil; configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 900; configuration.timeoutIntervalForResource = 1200
        return URLSession(configuration: configuration, delegate: OpenAINoRedirectDelegate(), delegateQueue: nil)
    }()
    private let cloud = OpenAIImageClient(session: StudioGenerator.cloudSession)
    private struct EngineSelection: Codable {
        var provider: GenerationProvider
        var model: OpenAIImageModel
        var title: String { provider == .openAI ? "OpenAI · \(model.rawValue)" : "On this Mac · FLUX.2 Klein 4B" }
    }
    private var selection: EngineSelection { EngineSelection(provider: provider, model: openAIModel) }
    @Published var busy = false
    @Published var status = "Your next little adventure starts here."
    @Published var completed = 0
    @Published var total = 1
    @Published var draft: NSImage?
    @Published var draftURL: URL?
    @Published var packURL: URL?
    @Published var recipe: StudioRecipe?
    @Published var error: String?
    @Published var ready = false
    @Published var installing = false
    private var process: Process?
    private var job: Task<Void, Never>?
    private var cancelled = false
    private var logHandle: FileHandle?
    let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("TinyMe/Generator", isDirectory: true)
    var executable: URL { root.appendingPathComponent("venv/bin/mflux-generate-flux2-edit") }
    var supported: Bool {
        #if arch(arm64)
        if #available(macOS 14, *) { return true }
        #endif
        return false
    }
    init() { refresh(); restoreDraft() }
    @discardableResult func saveAPIKey(_ key: String) -> Bool {
        guard !busy, !checkingAccess else { return false }
        do { try OpenAIKeyStore.save(key); hasAPIKey = true; accessStatus = "Saved in Keychain. Access hasn't been checked yet."; return true }
        catch { self.error = error.localizedDescription; return false }
    }
    func removeAPIKey() {
        guard !busy, !checkingAccess else { return }
        do { try OpenAIKeyStore.remove(); hasAPIKey = false; accessStatus = "API key removed from this Mac." }
        catch { self.error = error.localizedDescription }
    }
    func checkAccess() {
        guard !busy, !checkingAccess, hasAPIKey else { return }
        checkingAccess = true; accessStatus = "Checking model access…"
        let model = openAIModel
        Task {
            do {
                try await cloud.checkAccess(key: OpenAIKeyStore.read(), model: model)
                accessStatus = "Model access confirmed. No image was generated. API billing still applies to creation."
            } catch {
                accessStatus = "Access check failed."
                self.error = error.localizedDescription
            }
            checkingAccess = false
        }
    }
    func revealCreations() {
        let directory = root.appendingPathComponent("Creations")
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        NSWorkspace.shared.open(directory)
    }
    private struct DraftRecord: Codable {
        var portraitFolder: String
        var packFolder: String?
    }
    private func rememberDraft() throws {
        guard let draftURL else { return }
        let record = DraftRecord(portraitFolder: draftURL.deletingLastPathComponent().lastPathComponent,
                                 packFolder: packURL?.lastPathComponent)
        try JSONEncoder().encode(record).write(to: root.appendingPathComponent("latest-draft.json"), options: .atomic)
    }
    private func restoreDraft() {
        let creations = root.appendingPathComponent("Creations")
        var record = (try? Data(contentsOf: root.appendingPathComponent("latest-draft.json"))).flatMap { try? JSONDecoder().decode(DraftRecord.self, from: $0) }
        // Recover complete drafts made before draft persistence was introduced.
        if record == nil, let folders = try? FileManager.default.contentsOfDirectory(at: creations, includingPropertiesForKeys: [.contentModificationDateKey]) {
            let complete = folders.filter { UUID(uuidString: $0.lastPathComponent) != nil && FileManager.default.fileExists(atPath: $0.appendingPathComponent("character.png").path) }
            if let latest = complete.sorted(by: { ((try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast) > ((try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast) }).first {
                record = DraftRecord(portraitFolder: latest.lastPathComponent)
            }
        }
        guard let record, UUID(uuidString: record.portraitFolder) != nil else { return }
        let folder = creations.appendingPathComponent(record.portraitFolder)
        guard let recipeData = try? Data(contentsOf: folder.appendingPathComponent("recipe.json")),
              let saved = try? JSONDecoder().decode(StudioRecipe.self, from: recipeData),
              let image = NSImage(contentsOf: folder.appendingPathComponent("character.png")) else { return }
        draftURL = folder.appendingPathComponent("character.png"); draft = image; recipe = saved
        if let data = try? Data(contentsOf: folder.appendingPathComponent("engine.json")), let engine = try? JSONDecoder().decode(EngineSelection.self, from: data) {
            draftEngineName = engine.title
        }
        if let name = record.packFolder, UUID(uuidString: name) != nil {
            let pack = creations.appendingPathComponent(name)
            if FileManager.default.fileExists(atPath: pack.appendingPathComponent("character.json").path) {
                packURL = pack
                if let data = try? Data(contentsOf: pack.appendingPathComponent("engine.json")), let engine = try? JSONDecoder().decode(EngineSelection.self, from: data) { packEngineName = engine.title }
            }
        }
        status = "Your last draft is here, ready for another little look."
    }
    func refresh() {
        hasAPIKey = OpenAIKeyStore.exists()
        accessStatus = hasAPIKey ? "API key saved in Keychain. Check model access before creating." : "Add your API key to get started."
        ready = FileManager.default.fileExists(atPath: root.appendingPathComponent("engine-ready").path) &&
            FileManager.default.isExecutableFile(atPath: executable.path)
    }
    func showLog() { NSWorkspace.shared.open(root.appendingPathComponent("engine.log")) }
    func setup() {
        guard !busy, supported else { return }
        start("Setting up your on-device engine…", count: 1)
        installing = true
        job = Task {
            do {
                guard let script = Bundle.module.url(forResource: "setup-local", withExtension: "sh", subdirectory: "StudioResources") else { throw StudioError.invalidOutput }
                try await run(URL(fileURLWithPath: "/bin/bash"), [script.path, root.path])
                refresh(); completed = 1; status = "Engine ready. Your first creation downloads the model."
            } catch { report(error) }
            busy = false; installing = false; job = nil
        }
    }
    func create(reference: URL?, recipe: StudioRecipe, approvedCharacter: Data? = nil) {
        guard !busy, !checkingAccess, canGenerate else { return }
        let engine = selection
        start(engine.provider == .openAI ? "Creating with OpenAI… This can take a few minutes." : "Creating your little self on this Mac… First-time model downloads appear in the engine log.", count: 2)
        job = Task {
            do {
                let directory = try newDirectory()
                try JSONEncoder().encode(engine).write(to: directory.appendingPathComponent("engine.json"))
                var photo: URL?
                if recipe.subject == .person, let approvedCharacter {
                    let snapshot = directory.appendingPathComponent("reference.png")
                    try approvedCharacter.write(to: snapshot, options: .atomic); photo = snapshot
                } else if let reference, recipe.subject == .person {
                    let snapshot = directory.appendingPathComponent("reference.png")
                    try FileManager.default.copyItem(at: reference, to: snapshot); photo = snapshot
                }
                if recipe.subject == .person && photo == nil { throw StudioError.invalidOutput }
                let raw = directory.appendingPathComponent("render.png")
                let prompt = recipe.portraitPrompt + (approvedCharacter == nil ? "" : "\nThe reference is the user's APPROVED stylized desktop character. Preserve its exact face, hairstyle, skin tone and outfit as the canonical identity. Change only the requested artistic medium, retaining recognizable identity.")
                try await render(reference: photo, prompt: prompt, output: raw,
                                 width: engine.provider == .openAI || recipe.detailed ? 1024 : 768,
                                 height: engine.provider == .openAI || recipe.detailed ? 1024 : 768,
                                 seed: recipe.seed, engine: engine, detailed: recipe.detailed, sheet: false)
                completed = 1; status = "Tidying the edges for your desktop…"
                let output = directory.appendingPathComponent("character.png")
                try await prepareArtwork(raw, to: output, sheet: false)
                try Task.checkCancellation()
                guard let image = NSImage(contentsOf: output) else { throw StudioError.invalidOutput }
                try JSONEncoder().encode(recipe).write(to: directory.appendingPathComponent("recipe.json"))
                self.recipe = recipe; draftURL = output; draft = image; packURL = nil
                draftEngineName = engine.title
                try rememberDraft()
                completed = 2; status = "Meet your draft. Check the face and edges before using it."
            } catch { report(error) }
            busy = false; job = nil
        }
    }
    func animate() {
        guard !busy, !checkingAccess, canGenerate, let canonical = draftURL, let recipe else { return }
        let engine = selection
        start("Preparing the little gestures…", count: CharacterAction.allCases.count)
        job = Task {
            do {
                let directory = try newDirectory()
                try JSONEncoder().encode(engine).write(to: directory.appendingPathComponent("engine.json"))
                var animations: [String: [String]] = [:]
                for (index, action) in CharacterAction.allCases.enumerated() {
                    try Task.checkCancellation()
                    status = "Creating \(action.title.lowercased()) · \(index + 1) of \(total)…"
                    let raw = directory.appendingPathComponent("raw-\(action.rawValue).png")
                    try await render(reference: canonical, prompt: recipe.actionPrompt(action), output: raw,
                                     width: 1536, height: 1024, seed: recipe.seed + index, engine: engine, detailed: recipe.detailed, sheet: true)
                    let output = directory.appendingPathComponent("\(action.rawValue).png")
                    try await prepareArtwork(raw, to: output, sheet: true)
                    try FileManager.default.removeItem(at: raw)
                    animations[action.rawValue] = (0..<6).map { "\(action.rawValue).png#\($0 % 3),\($0 / 3),3,2" }
                    completed = index + 1
                }
                let pack = CharacterPack(name: "\(recipe.style.title) · TinyMe", framesPerSecond: 4,
                    animationFrameRates: ["sleep": 2, "read": 2, "giggle": 5, "walk-right": 6, "walk-left": 6],
                    oneShotAnimations: ["happy", "landing", "curious", "teary"], animations: animations, subject: recipe.subject)
                try JSONEncoder().encode(pack).write(to: directory.appendingPathComponent("character.json"))
                try JSONEncoder().encode(recipe).write(to: directory.appendingPathComponent("recipe.json"))
                packURL = directory; packEngineName = engine.title; try rememberDraft()
                status = "\(CharacterAction.allCases.count) actions created. Review the pack before applying it."
            } catch { report(error) }
            busy = false; job = nil
        }
    }
    func cancel() {
        cancelled = true; job?.cancel()
        process?.terminate()
        status = "Stopping… Your current desktop character is safe."
    }
    private func start(_ message: String, count: Int) {
        cancelled = false; error = nil; busy = true; status = message; total = count; completed = 0
    }
    private func report(_ error: Error) {
        if cancelled || error is CancellationError { status = "Creation stopped. You can try again whenever you like." }
        else { self.error = error.localizedDescription; status = "This creation needs another try. Your existing character is unchanged." }
    }
    private func newDirectory() throws -> URL {
        let directory = root.appendingPathComponent("Creations/\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
    private func render(reference: URL?, prompt: String, output: URL, width: Int, height: Int, seed: Int,
                        engine: EngineSelection, detailed: Bool, sheet: Bool) async throws {
        try Task.checkCancellation()
        if engine.provider == .openAI {
            let referencePNG = try reference.map { try Self.cloudReference($0) }
            let cloudPrompt = prompt
                .replacingOccurrences(of: "A single solid pale gray background for foreground extraction.", with: "A genuinely transparent background, zero alpha outside the character.")
                .replacingOccurrences(of: "A single solid pale gray background for clean foreground extraction.", with: "A genuinely transparent background, zero alpha outside the character.")
                .replacingOccurrences(of: "Single solid pale gray background with no cast shadows for foreground extraction.", with: "Fully transparent background in every cell. No ground shadows, matte, halo or grid lines.")
            let png = try await cloud.generate(key: OpenAIKeyStore.read(), model: engine.model, prompt: cloudPrompt,
                referencePNG: referencePNG, detailed: detailed, sheet: sheet)
            try Task.checkCancellation()
            guard let bitmap = NSBitmapImageRep(data: png), bitmap.pixelsWide == width, bitmap.pixelsHigh == height else { throw StudioError.invalidOutput }
            try png.write(to: output, options: .atomic)
            return
        }
        var arguments = ["--model", "flux2-klein-4b", "-q", "4", "--low-ram", "--steps", "4",
            "--prompt", prompt, "--seed", String(seed), "--width", String(width), "--height", String(height), "--output", output.path]
        if let reference { arguments += ["--image-paths", reference.path] }
        let command = reference == nil ? root.appendingPathComponent("venv/bin/mflux-generate-flux2") : executable
        try await run(command, arguments)
        guard FileManager.default.fileExists(atPath: output.path) else { throw StudioError.invalidOutput }
    }
    private func run(_ executable: URL, _ arguments: [String]) async throws {
        try Task.checkCancellation()
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let log = root.appendingPathComponent("engine.log")
        if !FileManager.default.fileExists(atPath: log.path) { FileManager.default.createFile(atPath: log.path, contents: nil) }
        let handle = try FileHandle(forWritingTo: log); try handle.seekToEnd()
        try handle.write(contentsOf: Data("\n--- TinyMe job \(Date()) ---\n".utf8))
        let process = Process(); process.executableURL = executable; process.arguments = arguments
        var environment = ProcessInfo.processInfo.environment
        environment["HF_HOME"] = root.appendingPathComponent("models").path
        environment["PYTHONUNBUFFERED"] = "1"
        environment["TOKENIZERS_PARALLELISM"] = "false"
        process.environment = environment; process.standardOutput = handle; process.standardError = handle
        self.process = process; self.logHandle = handle
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            process.terminationHandler = { process in
                Task { @MainActor in
                    try? handle.close(); self.process = nil; self.logHandle = nil
                    if self.cancelled { continuation.resume(throwing: CancellationError()) }
                    else if process.terminationStatus == 0 { continuation.resume() }
                    else { continuation.resume(throwing: StudioError.engineFailed(process.terminationStatus)) }
                }
            }
            do { try process.run() } catch { self.process = nil; try? handle.close(); continuation.resume(throwing: error) }
        }
        try Task.checkCancellation()
    }
    private static func cloudReference(_ url: URL) throws -> Data {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 1536] as CFDictionary),
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { throw StudioError.invalidOutput }
        return png
    }
    private func prepareArtwork(_ input: URL, to output: URL, sheet: Bool) async throws {
        try await Task.detached(priority: .userInitiated) {
            let data = try Data(contentsOf: input)
            if let bitmap = NSBitmapImageRep(data: data), bitmap.hasAlpha,
               Self.hasClearBackground(bitmap, sheet: sheet) {
                try data.write(to: output, options: .atomic)
                return
            }
            if #available(macOS 14, *) { try ForegroundCutout.make(input: input, output: output, sheet: sheet) }
            else { throw StudioError.unsupported }
        }.value
        try Task.checkCancellation()
    }
    nonisolated private static func hasClearBackground(_ bitmap: NSBitmapImageRep, sheet: Bool) -> Bool {
        let columns = sheet ? 3 : 1, rows = sheet ? 2 : 1
        guard bitmap.pixelsWide % columns == 0, bitmap.pixelsHigh % rows == 0 else { return false }
        let width = bitmap.pixelsWide / columns, height = bitmap.pixelsHigh / rows
        for row in 0..<rows { for column in 0..<columns {
            for (x, y) in [(0, 0), (width - 1, 0), (0, height - 1), (width - 1, height - 1)] {
                if (bitmap.colorAt(x: column * width + x, y: row * height + y)?.alphaComponent ?? 1) > 0.01 { return false }
            }
        } }
        return true
    }
}

enum StudioError: LocalizedError {
    case invalidOutput, engineFailed(Int32), unsupported, noSubject
    var errorDescription: String? {
        switch self {
        case .invalidOutput: return "The engine didn't produce a usable image. Open the engine log for details."
        case .engineFailed(let code): return "The local engine stopped (code \(code)). Check the engine log for download, storage or memory errors, then try again."
        case .unsupported: return "This output needs background removal, which requires macOS 14 or newer. Try another creation with transparent output, or import a finished transparent PNG."
        case .noSubject: return "The background remover couldn't find a clear character. Try creating again with a simpler silhouette."
        }
    }
}

@available(macOS 14, *)
private enum ForegroundCutout {
    static func make(input: URL, output: URL, sheet: Bool) throws {
        guard let bitmap = NSBitmapImageRep(data: try Data(contentsOf: input)), let source = bitmap.cgImage,
              let context = CGContext(data: nil, width: source.width, height: source.height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { throw StudioError.invalidOutput }
        let columns = sheet ? 3 : 1, rows = sheet ? 2 : 1
        guard source.width % columns == 0, source.height % rows == 0 else { throw StudioError.invalidOutput }
        let width = source.width / columns, height = source.height / rows
        for row in 0..<rows {
            for column in 0..<columns {
                guard let cell = source.cropping(to: CGRect(x: column * width, y: row * height, width: width, height: height)) else { throw StudioError.invalidOutput }
                let handler = VNImageRequestHandler(cgImage: cell)
                let request = VNGenerateForegroundInstanceMaskRequest()
                try handler.perform([request])
                guard let observation = request.results?.first, !observation.allInstances.isEmpty else { throw StudioError.noSubject }
                let buffer = try observation.generateMaskedImage(ofInstances: observation.allInstances, from: handler, croppedToInstancesExtent: false)
                let image = CIImage(cvPixelBuffer: buffer)
                guard let masked = CIContext().createCGImage(image, from: image.extent) else { throw StudioError.invalidOutput }
                context.draw(masked, in: CGRect(x: column * width, y: (rows - 1 - row) * height, width: width, height: height))
            }
        }
        guard let image = context.makeImage(), let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { throw StudioError.invalidOutput }
        try data.write(to: output, options: .atomic)
    }
}
