import SwiftUI
import RoutineCore

struct CharacterStudio: View {
    @ObservedObject var library: CharacterLibrary
    @ObservedObject var model: CompanionModel
    @State private var pose = "idle"
    @State private var replay = UUID()
    @State private var confirmRemove = false
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    private let plum = Color(red: 0.39, green: 0.28, blue: 0.47)

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("A LITTLE MORE YOU").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(2).foregroundStyle(plum.opacity(0.55))
                Text("Meet your tiny self.").font(.system(size: 29, weight: .bold, design: .rounded))
                Text("Detailed pixel art. Tiny gestures. Plenty of personality.").font(.system(size: 13)).foregroundStyle(.secondary)
            }
            HStack(alignment: .top, spacing: 18) {
                VStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 25).fill(Color(red: 0.89, green: 0.85, blue: 0.98))
                        if library.hasSavedArtwork {
                            TimelineView(.animation(minimumInterval: 1.0 / 20, paused: reduceMotion)) { context in
                                CustomCharacterView(library: library, activity: pose, time: context.date.timeIntervalSinceReferenceDate, still: reduceMotion)
                                    .id(replay)
                            }
                        } else {
                            VStack(spacing: 12) {
                                Image(systemName: "person.crop.square.badge.plus").font(.system(size: 38, weight: .light))
                                Text("Your character goes here").font(.system(size: 12, weight: .medium, design: .rounded))
                            }.foregroundStyle(plum.opacity(0.65))
                        }
                    }.frame(width: 240, height: 245)
                    Picker("Preview pose", selection: $pose) {
                        ForEach(CharacterAction.allCases) { Text($0.title).tag($0.rawValue) }
                    }.frame(width: 240)
                    Button("Replay expression") { replay = UUID() }.font(.caption).buttonStyle(.borderless)
                    Text(library.hasSavedArtwork ? "\(CharacterAction.allCases.count - library.missingActions.count) of \(CharacterAction.allCases.count) actions ready" : "Transparent PNGs keep the desktop clear.")
                        .font(.system(size: 10)).foregroundStyle(.secondary)
                    if library.hasSavedArtwork {
                        Text(CharacterAction(rawValue: pose)?.direction ?? "")
                            .font(.system(size: 10)).foregroundStyle(.secondary)
                            .frame(width: 240).fixedSize(horizontal: false, vertical: true)
                    }
                    if library.hasSavedArtwork {
                        Button(library.enabled ? "Use original companion" : "Use my artwork") {
                            if library.enabled { library.useOriginal() } else { library.enabled = true }
                        }.buttonStyle(.bordered)
                    }
                }
                VStack(alignment: .leading, spacing: 13) {
                    Label("Start with a clear photo", systemImage: "1.circle.fill").font(.system(size: 14, weight: .semibold, design: .rounded))
                    HStack(spacing: 12) {
                        if let photo = library.reference {
                            Image(nsImage: photo).resizable().scaledToFill().frame(width: 46, height: 54).clipShape(RoundedRectangle(cornerRadius: 9))
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Button(library.reference == nil ? "Choose reference photo…" : "Change reference photo…") { library.chooseReference() }
                            if library.reference != nil {
                                Button("Remove photo") { confirmRemove = true }.font(.caption).buttonStyle(.plain).foregroundStyle(.secondary)
                            }
                        }
                    }
                    Text("Your photo stays on this Mac. Automatic photo-to-character generation isn’t available in this version.")
                        .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    Divider()
                    Label("Bring your artwork to life", systemImage: "2.circle.fill").font(.system(size: 14, weight: .semibold, design: .rounded))
                    Text("Create your pixel character with an image tool, then import the finished artwork here.")
                        .font(.system(size: 12)).fixedSize(horizontal: false, vertical: true)
                    Button("Import character PNG…") { library.chooseArtwork() }.buttonStyle(.borderedProminent)
                    Button("Import animation folder…") { library.choosePack() }.buttonStyle(.bordered)
                    Button("Export full character brief…") { library.exportCreationBrief() }.buttonStyle(.borderless).font(.system(size: 11))
                    Text("A single PNG has gentle floating motion. An animation folder adds the matching actions for your reminders. Missing actions use the resting pose.")
                        .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            Spacer(minLength: 0)
            Label("Personal photos and imported artwork are stored locally, outside your GitHub project.", systemImage: "lock")
                .font(.system(size: 10)).foregroundStyle(.secondary)
        }
        .padding(28).frame(width: 690, height: 650, alignment: .topLeading)
        .foregroundStyle(plum).tint(model.preferences.accent.color).environment(\.colorScheme, .light)
        .background(Color(red: 0.99, green: 0.97, blue: 0.94))
        .alert("Artwork couldn't be loaded", isPresented: Binding(get: { library.error != nil }, set: { if !$0 { library.error = nil } })) {
            Button("OK") { library.error = nil }
        } message: { Text(library.error ?? "") }
        .confirmationDialog("Remove your saved reference photo?", isPresented: $confirmRemove) {
            Button("Remove photo", role: .destructive) { library.removeReference() }
        }
    }
}
