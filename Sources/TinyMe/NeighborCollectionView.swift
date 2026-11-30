import SwiftUI
import RoutineCore

private extension BuiltinNeighbor {
    var tint: Color {
        switch self {
        case .cat: return Color(red: 0.98, green: 0.88, blue: 0.79)
        case .dog: return Color(red: 0.89, green: 0.86, blue: 0.97)
        case .bunny: return Color(red: 0.89, green: 0.93, blue: 0.85)
        case .fox: return Color(red: 0.96, green: 0.87, blue: 0.84)
        }
    }
}
struct NeighborCollectionView: View {
    @ObservedObject var model: CompanionModel
    @ObservedObject var library: CharacterLibrary
    @AppStorage("defaultPet") private var selected = "cat"
    @AppStorage("neighborFavorites") private var saved = ""
    @State private var query = ""
    @State private var favoritesOnly = false
    @State private var meeting: BuiltinNeighbor?
    @Environment(\.accessibilityReduceMotion) private var reduced
    private var neighbors: [BuiltinNeighbor] {
        BuiltinNeighbor.allCases.filter { $0.matches(query) && (!favoritesOnly || favorites.contains($0.rawValue)) }
    }
    private var favorites: Set<String> { Set(saved.split(separator: ",").map(String.init)) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("Little Neighbors").font(.system(size: 29, weight: .bold, design: .rounded))
                        Text("A small circle of good company.").font(.system(size: 13)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { model.openStudio?() } label: { Label("Create your own", systemImage: "sparkles") }
                        .buttonStyle(.borderedProminent).controlSize(.large)
                }
                if library.hasSavedArtwork { personalCard }
                HStack(spacing: 12) {
                    HStack(spacing: 7) {
                        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        TextField("Find a little neighbor", text: $query).textFieldStyle(.plain)
                            .accessibilityLabel("Find a little neighbor")
                        if !query.isEmpty { Button { query = "" } label: { Image(systemName: "xmark.circle.fill") }.buttonStyle(.plain).accessibilityLabel("Clear search") }
                    }.padding(10).background(.white, in: RoundedRectangle(cornerRadius: 11))
                    Toggle(isOn: $favoritesOnly) { Label("Saved", systemImage: "heart") }
                        .toggleStyle(.button).controlSize(.large)
                }
                if neighbors.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: favoritesOnly ? "heart" : "magnifyingglass").font(.system(size: 26)).foregroundStyle(.secondary)
                        Text(favoritesOnly ? "A place for your favorites." : "No little neighbors found.").font(.system(size: 16, weight: .semibold, design: .rounded))
                        Text(favoritesOnly ? "Tap a heart to save someone here." : "Try a name, like Clover, or a kind, like fox.").foregroundStyle(.secondary).font(.system(size: 12))
                    }.frame(maxWidth: .infinity).padding(40)
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                    ForEach(neighbors) { neighbor in card(neighbor) }
                }
                HStack(spacing: 7) {
                    Image(systemName: "leaf")
                    Text("Ready to join you. No account or generation needed.")
                }.font(.system(size: 11)).foregroundStyle(.secondary).padding(.bottom, 8)
            }.padding(28)
        }.background(Color(red: 0.99, green: 0.98, blue: 0.95))
            .sheet(item: $meeting) { neighbor in
                NeighborMeetView(neighbor: neighbor, model: model, active: !library.hasArtwork && BuiltinNeighbor.saved(selected) == neighbor) {
                    bringHome(neighbor); meeting = nil
                }
            }
    }
    private var personalCard: some View {
        HStack(spacing: 16) {
            TimelineView(.animation(minimumInterval: 0.2, paused: reduced || model.reduceMotion)) { context in
                CustomCharacterView(library: library, activity: "idle", time: context.date.timeIntervalSinceReferenceDate, still: reduced || model.reduceMotion)
                    .scaleEffect(0.48).frame(width: 88, height: 95)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text("Your little you").font(.system(size: 17, weight: .bold, design: .rounded))
                Text("Your own familiar face, always here.").font(.system(size: 12)).foregroundStyle(.secondary)
                Label(library.hasArtwork ? "Keeping you company" : "Saved on this Mac", systemImage: library.hasArtwork ? "checkmark.circle.fill" : "person.crop.circle")
                    .font(.system(size: 10, weight: .medium)).foregroundStyle(model.preferences.accent.color)
            }
            Spacer()
            Button(library.hasArtwork ? "At home" : "Bring me back") {
                library.enabled = true; model.companionVisible = true; model.visibilityChanged?()
            }.buttonStyle(.bordered).disabled(library.hasArtwork)
        }.padding(14).background(Color.white.opacity(0.88), in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(model.preferences.accent.color.opacity(0.13)))
    }
    private func card(_ neighbor: BuiltinNeighbor) -> some View {
        let active = !library.hasArtwork && BuiltinNeighbor.saved(selected) == neighbor
        return VStack(alignment: .leading, spacing: 13) {
            ZStack(alignment: .topTrailing) {
                Button { meeting = neighbor } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18).fill(neighbor.tint.opacity(0.58))
                        Ellipse().fill(.white.opacity(0.55)).frame(width: 180, height: 90).offset(y: 30)
                        TimelineView(.animation(minimumInterval: 0.15, paused: reduced || model.reduceMotion)) { context in
                            DefaultPixelPet(time: reduced || model.reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate,
                                activity: "idle", dog: neighbor == .dog, neighbor: neighbor).scaleEffect(0.8)
                        }
                    }.frame(height: 165).clipped()
                }.buttonStyle(.plain).accessibilityLabel("Meet \(neighbor.name)")
                Button { toggleFavorite(neighbor) } label: {
                    Image(systemName: favorites.contains(neighbor.rawValue) ? "heart.fill" : "heart")
                        .font(.system(size: 13, weight: .medium)).foregroundStyle(model.preferences.accent.color)
                        .frame(width: 30, height: 30).background(.white.opacity(0.85), in: Circle())
                }.buttonStyle(.plain).padding(10).accessibilityLabel("\(favorites.contains(neighbor.rawValue) ? "Unsave" : "Save") \(neighbor.name)")
            }
            HStack(alignment: .firstTextBaseline) {
                Text(neighbor.name).font(.system(size: 19, weight: .bold, design: .rounded))
                Spacer()
                Text(neighbor.kind).font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary)
            }
            Text(neighbor.note).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(2).frame(height: 34, alignment: .top)
            HStack {
                Button("Meet \(neighbor.name)") { meeting = neighbor }.buttonStyle(.plain).font(.system(size: 11, weight: .medium))
                Spacer()
                Button(active ? "At home ✓" : "Bring home") { bringHome(neighbor) }
                    .buttonStyle(.borderedProminent).controlSize(.small).disabled(active)
                    .accessibilityLabel(active ? "\(neighbor.name) is at home" : "Bring \(neighbor.name) home")
            }
        }.padding(14).background(.white, in: RoundedRectangle(cornerRadius: 23))
            .overlay(RoundedRectangle(cornerRadius: 23).stroke(active ? model.preferences.accent.color.opacity(0.4) : Color.black.opacity(0.04), lineWidth: 1))
    }
    private func bringHome(_ neighbor: BuiltinNeighbor) {
        selected = neighbor.rawValue; library.enabled = false
        model.preferences.friendship = false
        model.companionVisible = true; model.visibilityChanged?()
    }
    private func toggleFavorite(_ neighbor: BuiltinNeighbor) {
        var values = favorites
        if values.contains(neighbor.rawValue) { values.remove(neighbor.rawValue) } else { values.insert(neighbor.rawValue) }
        saved = values.sorted().joined(separator: ",")
    }
}
private struct NeighborMeetView: View {
    let neighbor: BuiltinNeighbor
    @ObservedObject var model: CompanionModel
    let active: Bool
    let bringHome: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var action = "idle"
    @State private var replay = UUID()
    private let moments = [("idle", "Rest"), ("walk-right", "Walk"), ("happy", "Happy"), ("giggle", "Giggle"), ("wave", "Wave"), ("dragged", "Picked up"), ("teary", "Little tears"), ("sleep", "Sleep")]
    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text("MEET A LITTLE NEIGHBOR").font(.system(size: 9, weight: .bold)).tracking(1.3).foregroundStyle(.secondary)
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark") }.buttonStyle(.plain).accessibilityLabel("Close neighbor preview")
            }
            TimelineView(.animation(minimumInterval: 0.05, paused: reduced || model.reduceMotion)) { context in
                ZStack {
                    DefaultPixelPet(time: reduced || model.reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate,
                        activity: action, dog: neighbor == .dog, neighbor: neighbor).id(replay)
                    if action == "giggle" {
                        InteractionEffects(activity: "giggle", age: context.date.timeIntervalSinceReferenceDate,
                            still: reduced || model.reduceMotion, fallbackTears: false)
                    }
                }
            }.frame(width: 350, height: 225).background(neighbor.tint.opacity(0.65), in: RoundedRectangle(cornerRadius: 26))
            VStack(spacing: 6) {
                Text(neighbor.name).font(.system(size: 28, weight: .bold, design: .rounded))
                Text(neighbor.note).font(.system(size: 13)).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            HStack {
                Picker("Preview moment", selection: $action) { ForEach(moments, id: \.0) { Text($0.1).tag($0.0) } }.frame(width: 220)
                Button("Again") { replay = UUID(); if action == "sleep" { model.sleepySound(preview: true) } }
            }
            Text("Walks, gentle pats, reminders and sleepy moments.").font(.system(size: 11)).foregroundStyle(.secondary)
            Button(active ? "Already keeping you company" : "Bring \(neighbor.name) home", action: bringHome)
                .buttonStyle(.borderedProminent).controlSize(.large).disabled(active)
            Text("Your personal character stays saved.").font(.system(size: 10)).foregroundStyle(.secondary)
        }.onChange(of: action) { value in if value == "sleep" { model.sleepySound(preview: true) } }
        .padding(28).frame(width: 410).tint(model.preferences.accent.color)
            .background(Color(red: 0.99, green: 0.98, blue: 0.96)).environment(\.colorScheme, .light)
    }
}
