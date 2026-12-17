import SwiftUI
import RoutineCore

enum TinyPalette {
    static let ivory = Color(red: 0.995, green: 0.989, blue: 0.974)
    static let ink = Color(red: 0.215, green: 0.17, blue: 0.295)
    static let muted = Color(red: 0.44, green: 0.405, blue: 0.50)
    static let lilac = Color(red: 0.925, green: 0.895, blue: 0.99)
    static let peach = Color(red: 1, green: 0.905, blue: 0.82)
}

extension CompanionModel {
    func sampleMoment(_ moment: String, pet: BuiltinNeighbor?) {
        if moment == "wave" {
            guard greetingSound else { return }
            if let pet { previewSound?(.greeting(for: pet), preferences.soundStyle) }
            else { speakGreeting?(.preview) }
            return
        }
        guard preferences.interactionSounds else { return }
        let cue: CompanionSound
        switch moment {
        case "sleep" where preferences.sleepSounds: cue = .sleepy
        case "giggle", "happy": cue = .giggle
        case "teary": cue = .teary
        case "dragged": cue = .pickup
        case "landing": cue = .landing
        case "celebrate": cue = .reward
        default: return
        }
        playReaction(cue, source: pet == nil ? .companion : .pet)
    }
}

struct CompanionWorld: View {
    @ObservedObject var model: CompanionModel
    @ObservedObject var library: CharacterLibrary
    let neighbor: BuiltinNeighbor
    var personal = false
    @Binding var moment: String
    var replay = 0
    var interactive = true
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var dusk = false
    @State private var start = Date()
    private var still: Bool { reduced || model.reduceMotion }
    private var night: Bool { moment == "sleep" || dusk }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Garden(night: night, still: still)
                TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { clock in
                    let age = still ? 0.3 : max(0, clock.date.timeIntervalSince(start))
                    let time = still ? 0 : clock.date.timeIntervalSinceReferenceDate
                    let walking = moment == "walk-right" && !still
                    let reach = geo.size.width * (model.preferences.walkLength == .long ? 0.245 : 0.105)
                    let phase = age * model.preferences.walkSpeed * 1.8 / max(1, reach)
                    let pose = walking && cos(phase) < 0 ? "walk-left" : moment
                    let distance = walking ? sin(phase) * reach : 0
                    let traveled = cos(phase) < 0 ? reach - distance : reach + distance
                    let stride = walking ? (traveled / 42).truncatingRemainder(dividingBy: 1) : nil
                    ZStack {
                        if personal {
                            CustomCharacterView(library: library, activity: pose, time: time, still: still, stridePhase: stride, elapsed: age)
                        } else {
                            if pose != "dragged" {
                                Ellipse().fill(.black.opacity(0.14)).frame(width: 120, height: 14).offset(y: 88)
                            }
                            DefaultPixelPet(time: time, activity: pose, dog: neighbor == .dog, neighbor: neighbor, stridePhase: stride)
                        }
                        InteractionEffects(activity: moment, age: age, still: still, fallbackTears: personal && library.frames["teary"] == nil)
                    }
                    .scaleEffect(min(1.2, geo.size.height / 250) * (personal ? 1 : 0.89))
                    .offset(x: distance, y: geo.size.height * 0.024)
                }.id(start).allowsHitTesting(false)
                if interactive {
                    Button {
                        moment = moment == "giggle" ? "wave" : "giggle"
                        model.sampleMoment(moment, pet: personal ? nil : neighbor)
                    } label: { Color.clear.contentShape(Rectangle()) }
                        .buttonStyle(.plain).accessibilityLabel("Play with your companion")
                }
            }.frame(width: geo.size.width, height: geo.size.height)
            .overlay(alignment: .topTrailing) {
                if interactive {
                    Button {
                        if moment == "sleep" { moment = "idle"; dusk = false }
                        else { dusk.toggle() }
                    } label: {
                        Image(systemName: night ? "sun.max.fill" : "moon.stars.fill")
                            .font(.system(size: 15, weight: .semibold)).frame(width: 34, height: 34)
                            .foregroundStyle(night ? Color.orange : TinyPalette.ink)
                            .background(.white.opacity(0.93), in: Circle())
                    }.buttonStyle(.plain).help(night ? "Switch to daylight" : "Switch to moonlight")
                        .accessibilityLabel(night ? "Switch to daylight" : "Switch to moonlight").padding(14)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
        .onChange(of: moment) { _ in start = Date() }
        .onChange(of: replay) { _ in start = Date() }
    }
}

struct MyCompanionsView: View {
    @ObservedObject var model: CompanionModel
    @ObservedObject var library: CharacterLibrary
    @AppStorage("defaultPet") private var selected = "cat"
    @State private var moment = "wave"
    @State private var replay = 0
    private var neighbor: BuiltinNeighbor { BuiltinNeighbor.saved(selected) }
    private var name: String {
        let nick = model.preferences.nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        return !nick.isEmpty && nick != "TinyMe" ? nick : library.hasArtwork ? "Little me" : neighbor.name
    }
    private let moments = [("wave", "Say hi", "hand.wave.fill"), ("giggle", "Giggle", "heart.fill"),
                           ("walk-right", "Stroll", "figure.walk"), ("work", "Focus", "headphones"), ("sleep", "Sleep", "moon.stars.fill")]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("My companions").font(.system(size: 28, weight: .bold, design: .rounded))
                        Text("Tap your companion or try a moment below.").font(.system(size: 13)).foregroundStyle(TinyPalette.muted)
                    }
                    Spacer()
                    Button { model.openStudio?() } label: { Label("Create a character", systemImage: "plus") }
                        .buttonStyle(SoftButton(fill: model.preferences.accent.color, ink: .white, prominent: true))
                }
                VStack(spacing: 0) {
                    CompanionWorld(model: model, library: library, neighbor: neighbor, personal: library.hasArtwork, moment: $moment, replay: replay)
                        .frame(height: 292)
                    HStack(spacing: 10) {
                        Text(name).font(.system(size: 20, weight: .bold, design: .rounded)).lineLimit(1)
                        Circle().fill(model.companionVisible ? Color(red: 0.24, green: 0.66, blue: 0.48) : .gray).frame(width: 7, height: 7)
                        Text(model.companionVisible ? "On desktop" : "Hidden").font(.system(size: 12, weight: .medium)).foregroundStyle(TinyPalette.muted)
                        Spacer()
                        Button { model.companionVisible.toggle(); model.visibilityChanged?() } label: {
                            Label(model.companionVisible ? "Hide" : "Show", systemImage: model.companionVisible ? "eye.slash" : "eye")
                        }.buttonStyle(.plain).font(.system(size: 12, weight: .semibold)).foregroundStyle(model.preferences.accent.color)
                    }.padding(.horizontal, 10).padding(.top, 14).padding(.bottom, 12)
                    HStack(spacing: 8) {
                        ForEach(moments, id: \.0) { item in
                            Button {
                                if moment == item.0 { replay += 1 }
                                moment = item.0
                                model.sampleMoment(moment, pet: library.hasArtwork ? nil : neighbor)
                            } label: {
                                HStack(spacing: 7) {
                                    Image(systemName: item.2).foregroundStyle(item.0 == "giggle" ? Color(red: 0.91, green: 0.35, blue: 0.51) : model.preferences.accent.color)
                                    Text(item.1)
                                }.font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .frame(maxWidth: .infinity).frame(height: 40)
                                    .background(model.preferences.accent.color.opacity(moment == item.0 ? 0.16 : 0.045), in: RoundedRectangle(cornerRadius: 13))
                                    .overlay(RoundedRectangle(cornerRadius: 13).stroke(model.preferences.accent.color.opacity(moment == item.0 ? 0.45 : 0.05)))
                                    .contentShape(Rectangle())
                            }.buttonStyle(.plain).accessibilityAddTraits(moment == item.0 ? .isSelected : [])
                        }
                    }.padding(.horizontal, 6).padding(.bottom, 7)
                }.padding(9).background(.white, in: RoundedRectangle(cornerRadius: 29))
                    .overlay(RoundedRectangle(cornerRadius: 29).stroke(TinyPalette.ink.opacity(0.075)))
                    .shadow(color: TinyPalette.ink.opacity(0.06), radius: 9, y: 4)
                quickLinks
                if library.hasSavedArtwork && !library.hasArtwork {
                    Button("Bring back my saved character") {
                        library.enabled = true; model.companionVisible = true; model.visibilityChanged?()
                    }.buttonStyle(.borderless).font(.system(size: 12, weight: .semibold))
                }
            }.padding(28)
        }.background(TinyPalette.ivory)
    }
    private var quickLinks: some View {
        HStack(spacing: 16) {
            Button { model.homeSection = .reminders } label: {
                TimelineView(.periodic(from: .now, by: 60)) { clock in
                    let next = model.routine.upcoming(after: clock.date, waterDue: model.waterDue)
                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Label("Up next", systemImage: "bell.fill").foregroundStyle(Color(red: 0.62, green: 0.31, blue: 0.15))
                            Spacer()
                            Image(systemName: "chevron.right")
                        }.font(.system(size: 12, weight: .semibold, design: .rounded))
                        Text(next?.title ?? "Add a reminder").lineLimit(1).font(.system(size: 17, weight: .bold, design: .rounded))
                        Text(next.map { when($0.due) } ?? "Plan a break or a little stretch").font(.system(size: 12, weight: .medium))
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(18)
                }.frame(height: 113).background(TinyPalette.peach, in: RoundedRectangle(cornerRadius: 21))
            }.buttonStyle(.plain)
            Button { model.homeSection = .neighbors } label: {
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Meet the neighbors").font(.system(size: 17, weight: .bold, design: .rounded)).fixedSize(horizontal: false, vertical: true)
                        Label("Discover", systemImage: "arrow.right.circle.fill").font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundStyle(model.preferences.accent.color)
                    }
                    Spacer(minLength: 0)
                    ZStack {
                        DefaultPixelPet(time: 0, activity: "wave", dog: true).scaleEffect(0.41).offset(x: -26, y: -8)
                        DefaultPixelPet(time: 0, activity: "giggle", dog: false).scaleEffect(0.39).offset(x: 24, y: 13)
                    }.frame(width: 125, height: 100).allowsHitTesting(false)
                }.padding(.leading, 18).padding(.trailing, 9).frame(maxWidth: .infinity).frame(height: 113)
                    .background(TinyPalette.lilac, in: RoundedRectangle(cornerRadius: 21))
            }.buttonStyle(.plain)
        }
    }
    private func when(_ due: Date) -> String {
        let day = Calendar.current.isDateInToday(due) ? "Today" : Calendar.current.isDateInTomorrow(due) ? "Tomorrow" : due.formatted(.dateTime.weekday(.wide))
        return day + " · " + due.formatted(date: .omitted, time: .shortened)
    }
}
