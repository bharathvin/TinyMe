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
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("Little Neighbors").font(.system(size: 29, weight: .bold, design: .rounded))
                        Text("Pick a friend to try their sounds and gestures.").font(.system(size: 13)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { model.openStudio?() } label: { Label("Create your own", systemImage: "sparkles") }
                        .buttonStyle(SoftButton(fill: model.preferences.accent.color, ink: .white, prominent: true))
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
            }.padding(28)
        }.background(TinyPalette.ivory)
            .sheet(item: $meeting) { neighbor in
                NeighborMeetView(neighbor: neighbor, model: model, active: !library.hasArtwork && BuiltinNeighbor.saved(selected) == neighbor) {
                    bringHome(neighbor); meeting = nil
                }
            }
    }
    private var personalCard: some View {
        HStack(spacing: 13) {
            CustomCharacterView(library: library, activity: "wave", time: 0, still: true)
                .scaleEffect(0.32).frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 3) {
                Text("Your little you").font(.system(size: 16, weight: .bold, design: .rounded))
                Text(library.hasArtwork ? "Your current companion" : "Saved on this Mac")
                    .font(.system(size: 12)).foregroundStyle(TinyPalette.muted)
            }
            Spacer()
            if library.hasArtwork {
                Label("At home", systemImage: "checkmark.circle.fill").foregroundStyle(model.preferences.accent.color)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
            } else {
                Button("Bring me back") {
                    library.enabled = true; model.companionVisible = true; model.visibilityChanged?()
                }.buttonStyle(SoftButton())
            }
        }.padding(.vertical, 4).padding(.horizontal, 16)
            .background(TinyPalette.lilac.opacity(0.65), in: RoundedRectangle(cornerRadius: 17))
    }

    private func card(_ neighbor: BuiltinNeighbor) -> some View {
        let active = !library.hasArtwork && BuiltinNeighbor.saved(selected) == neighbor
        let saved = favorites.contains(neighbor.rawValue)
        return VStack(spacing: 9) {
            ZStack(alignment: .topTrailing) {
                Button { meeting = neighbor } label: {
                    ZStack {
                        LinearGradient(colors: [neighbor.tint, neighbor.tint.opacity(0.56)], startPoint: .top, endPoint: .bottom)
                        Ellipse().fill(.white.opacity(0.68)).frame(width: 155, height: 32).offset(y: 48)
                        ForEach(0..<4) { index in
                            Image(systemName: index % 2 == 0 ? "sparkle" : "heart.fill")
                                .font(.system(size: [15, 9, 12, 9][index]))
                                .foregroundStyle(.white.opacity(0.92))
                                .offset(x: [-97, -83, 93, 76][index], y: [-17, -33, 20, -19][index])
                        }
                        NeighborCardPet(neighbor: neighbor, still: reduced || model.reduceMotion)
                    }.frame(maxWidth: .infinity).frame(height: 137)
                        .clipShape(RoundedRectangle(cornerRadius: 15)).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel("Meet \(neighbor.name)")
                Button { toggleFavorite(neighbor) } label: {
                    Image(systemName: saved ? "heart.fill" : "heart")
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(saved ? Color.pink : TinyPalette.ink)
                        .frame(width: 30, height: 30).background(.white.opacity(0.9), in: Circle())
                }.buttonStyle(.plain).padding(9).accessibilityLabel("\(saved ? "Unsave" : "Save") \(neighbor.name)")
            }
            HStack {
                Button { meeting = neighbor } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(neighbor.name).font(.system(size: 17, weight: .bold, design: .rounded))
                        Text(neighbor.kind).font(.system(size: 12)).foregroundStyle(TinyPalette.muted)
                    }
                }.buttonStyle(.plain)
                Spacer()
                Button(active ? "At home ✓" : "Bring home") { bringHome(neighbor) }
                    .buttonStyle(SoftButton(fill: model.preferences.accent.color.opacity(0.1), ink: model.preferences.accent.color))
                    .disabled(active).accessibilityLabel(active ? "\(neighbor.name) is at home" : "Bring \(neighbor.name) home")
            }.padding(.horizontal, 6).padding(.bottom, 3)
        }.padding(9).background(.white, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(active ? model.preferences.accent.color : TinyPalette.ink.opacity(0.07)))
            .shadow(color: TinyPalette.ink.opacity(0.045), radius: 6, y: 3)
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
    @StateObject private var previewLibrary = CharacterLibrary(loadSaved: false)
    @State private var action = "wave"
    @State private var replay = 0
    private let moments = [("idle", "Rest"), ("walk-right", "Walk"), ("happy", "Happy"), ("giggle", "Giggle"), ("wave", "Wave"), ("dragged", "Picked up"), ("teary", "Little tears"), ("sleep", "Sleep"), ("work", "Focus"), ("meal", "Breakfast"), ("read", "Read"), ("water", "Water")]
    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text("MEET A LITTLE NEIGHBOR").font(.system(size: 9, weight: .bold)).tracking(1.3).foregroundStyle(.secondary)
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark") }.buttonStyle(.plain).accessibilityLabel("Close neighbor preview")
            }
            CompanionWorld(model: model, library: previewLibrary, neighbor: neighbor, moment: $action, replay: replay)
                .frame(height: 225)
            VStack(spacing: 6) {
                Text(neighbor.name).font(.system(size: 28, weight: .bold, design: .rounded))
                Text(neighbor.note).font(.system(size: 13)).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                ForEach(moments, id: \.0) { moment in
                    Button {
                        action = moment.0; replay += 1
                        model.sampleMoment(action, pet: neighbor)
                    } label: {
                        Text(moment.1).font(.system(size: 11, weight: .medium, design: .rounded))
                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(action == moment.0 ? model.preferences.accent.color.opacity(0.15) : .white, in: RoundedRectangle(cornerRadius: 12))
                    }.buttonStyle(.plain).accessibilityAddTraits(action == moment.0 ? .isSelected : [])
                }
            }
            Button(active ? "Already keeping you company" : "Bring \(neighbor.name) home", action: bringHome)
                .buttonStyle(.borderedProminent).controlSize(.large).disabled(active)
            Text("Your personal character stays saved.").font(.system(size: 10)).foregroundStyle(.secondary)
        }.padding(28).frame(width: 470).tint(model.preferences.accent.color)
            .background(Color(red: 0.99, green: 0.98, blue: 0.96)).environment(\.colorScheme, .light)
    }
}


/// A preview is silent. Only stroking the pet itself should make the hearts appear.
private struct NeighborCardPet: View {
    let neighbor: BuiltinNeighbor
    let still: Bool
    @State private var inside = false
    @State private var smile = HoverSmile()

    var body: some View {
        TimelineView(.animation(minimumInterval: inside ? 1 / 24 : 0.2, paused: still)) { clock in
            let time = still ? 0 : clock.date.timeIntervalSinceReferenceDate
            let moving = !still && smile.isActive(at: clock.date)
            ZStack {
                DefaultPixelPet(time: time, activity: moving ? "giggle" : "idle", dog: neighbor == .dog, neighbor: neighbor)
                if moving { InteractionEffects(activity: "giggle", age: time, still: false, fallbackTears: false) }
            }.scaleEffect(0.62)
        }
        .frame(width: 108, height: 116)
        .contentShape(Rectangle())
        .onContinuousHover { phase in
            switch phase {
            case .active:
                inside = true
                _ = smile.update(at: Date(), pointer: NSEvent.mouseLocation, inside: true, eligible: !still, pats: false)
            case .ended:
                inside = false
                smile = HoverSmile()
            }
        }
    }
}
