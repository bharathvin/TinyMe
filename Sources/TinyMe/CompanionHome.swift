import SwiftUI
import RoutineCore

enum HomeSection: String, CaseIterable { case companions, neighbors, reminders, settings }

extension AccentTheme {
    var color: Color {
        switch self {
        case .lavender: return Color(red: 0.48, green: 0.35, blue: 0.65)
        case .sage: return Color(red: 0.30, green: 0.48, blue: 0.38)
        case .peach: return Color(red: 0.72, green: 0.39, blue: 0.33)
        case .sky: return Color(red: 0.29, green: 0.46, blue: 0.68)
        }
    }
}

struct CompanionHome: View {
    @ObservedObject var model: CompanionModel
    @ObservedObject var library: CharacterLibrary
    @State private var category: SettingsCategory = .appearance
    private var inSettings: Bool { model.homeSection == .settings }
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: inSettings ? 3 : 7) {
                HStack(spacing: 8) {
                    Image(nsImage: GardenArt.icon).resizable().scaledToFit().frame(width: 43, height: 43)
                    Text("TinyMe").font(.system(size: 24, weight: .heavy, design: .rounded))
                }.padding(.leading, 4).padding(.top, 4).padding(.bottom, inSettings ? 10 : 25)
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: inSettings ? 3 : 7) {
                        navigation("My companions", symbol: "house.fill", section: .companions)
                        navigation("Discover", symbol: "pawprint.fill", section: .neighbors)
                        Button { model.openStudio?() } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "paintbrush.pointed.fill").frame(width: 20)
                                Text("Studio")
                                Spacer()
                                Image(systemName: "arrow.up.right").font(.caption)
                            }.font(.system(size: 14, weight: .semibold, design: .rounded))
                                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 13).frame(height: inSettings ? 36 : 44).contentShape(Rectangle())
                        }.buttonStyle(.plain).help("Create a character")
                        Divider().padding(.vertical, inSettings ? 7 : 13).padding(.horizontal, 12)
                        navigation("Reminders", symbol: "bell.fill", section: .reminders)
                        navigation("Settings", symbol: "gearshape.fill", section: .settings)
                        if inSettings {
                            ForEach(SettingsCategory.allCases) { item in
                                Button { category = item } label: {
                                    HStack(spacing: 9) {
                                        Image(systemName: item.icon).frame(width: 18)
                                        Text(item.rawValue)
                                        Spacer()
                                    }
                                    .font(.system(size: 13, weight: category == item ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(category == item ? model.preferences.accent.color : TinyPalette.ink.opacity(0.85))
                                    .padding(.leading, 12).frame(height: 34).contentShape(Rectangle())
                                    .background(category == item ? .white.opacity(0.95) : .clear, in: RoundedRectangle(cornerRadius: 11))
                                }.buttonStyle(.plain).accessibilityAddTraits(category == item ? .isSelected : [])
                            }.padding(.leading, 17)
                        }
                    }
                }
                Button {
                    if model.quietUntil != nil { model.quietUntil = nil }
                    else { model.quietUntil = Date().addingTimeInterval(1800) }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: model.isQuiet ? "moon.zzz.fill" : "moon.fill")
                            .font(.system(size: 16)).foregroundStyle(model.preferences.accent.color)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(model.quietUntil == nil ? "Quick pause" : "End pause")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                            Text(model.quietUntil.map { "Until " + $0.formatted(date: .omitted, time: .shortened) } ?? "Pause for 30 min")
                                .font(.system(size: 11)).foregroundStyle(TinyPalette.muted)
                        }
                        Spacer(minLength: 0)
                    }.padding(14).background(.white.opacity(0.77), in: RoundedRectangle(cornerRadius: 16))
                }.buttonStyle(.plain)
            }.padding(16).frame(width: 211).frame(maxHeight: .infinity)
            .background(LinearGradient(colors: [TinyPalette.lilac.opacity(0.62), Color(red: 0.99, green: 0.94, blue: 0.94)], startPoint: .top, endPoint: .bottom))
            Rectangle().fill(.black.opacity(0.05)).frame(width: 1)
            Group {
                if model.homeSection == .companions { MyCompanionsView(model: model, library: library) }
                else if model.homeSection == .neighbors { NeighborCollectionView(model: model, library: library) }
                else if model.homeSection == .reminders { RoutineView(model: model, library: library) }
                else { CompanionSettingsView(model: model, library: library, category: category) }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .foregroundStyle(TinyPalette.ink)
        .tint(model.preferences.accent.color).environment(\.colorScheme, .light)
        .alert("That setting couldn't be updated", isPresented: Binding(get: { model.settingsError != nil }, set: { if !$0 { model.settingsError = nil } })) {
            Button("OK") { model.settingsError = nil }
        } message: { Text(model.settingsError ?? "") }
    }

    private func navigation(_ title: String, symbol: String, section: HomeSection) -> some View {
        Button { model.homeSection = section } label: {
            HStack(spacing: 10) {
                Image(systemName: symbol).frame(width: 20)
                Text(title)
                Spacer(minLength: 0)
                if section == .reminders && !model.routine.pending.isEmpty {
                    Text(String(model.routine.pending.count)).font(.system(size: 11, weight: .bold, design: .rounded))
                        .padding(.horizontal, 6).frame(height: 20)
                        .foregroundStyle(model.preferences.accent.color).background(.white, in: Capsule())
                }
            }.font(.system(size: 14, weight: .semibold, design: .rounded))
                .padding(.horizontal, 13).frame(height: inSettings ? 36 : 44).contentShape(Rectangle())
                .foregroundStyle(model.homeSection == section ? .white : TinyPalette.ink)
                .background(model.homeSection == section ? model.preferences.accent.color : .clear, in: RoundedRectangle(cornerRadius: 14))
        }.buttonStyle(.plain)
    }
}
