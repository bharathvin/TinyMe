import SwiftUI
import RoutineCore

enum SettingsCategory: String, CaseIterable, Identifiable {
    case appearance = "Appearance", movement = "Movement", reactions = "Reactions", sounds = "Sounds"
    case together = "Together", quiet = "Quiet time", desktop = "Desktop"
    var id: Self { self }
    var icon: String {
        switch self {
        case .appearance: return "paintpalette.fill"
        case .movement: return "figure.walk"
        case .reactions: return "hand.wave.fill"
        case .sounds: return "waveform"
        case .together: return "pawprint.fill"
        case .quiet: return "moon.stars.fill"
        case .desktop: return "macwindow"
        }
    }
}

struct CompanionSettingsView: View {
    @ObservedObject var model: CompanionModel
    @ObservedObject var library: CharacterLibrary
    let category: SettingsCategory
    @Environment(\.accessibilityReduceMotion) private var systemStill
    @AppStorage("defaultPet") private var pet = "cat"
    @State private var moment = "wave"
    @State private var replay = 0
    private var accent: Color { model.preferences.accent.color }
    private var neighbor: BuiltinNeighbor { BuiltinNeighbor.saved(pet) }
    private var still: Bool { systemStill || model.reduceMotion }
    private var available: Bool {
        model.companionVisible && model.currentReminder == nil && model.focusEnd == nil &&
        !model.isDragging && !model.isFalling
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(category.rawValue).font(.system(size: 28, weight: .bold, design: .rounded))
                Spacer()
                Label("Saves automatically", systemImage: "checkmark.circle")
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(TinyPalette.muted)
            }.padding(.horizontal, 28).padding(.top, 28).padding(.bottom, 18)
            ScrollView {
                VStack(alignment: .leading, spacing: 17) {
                    switch category {
                    case .appearance: appearance
                    case .movement: movement
                    case .sounds: sounds
                    case .reactions: reactions
                    case .together: together
                    case .quiet: quiet
                    case .desktop: desktop
                    }
                }.padding(.horizontal, 28).padding(.bottom, 28)
            }.id(category)
        }.background(TinyPalette.ivory)
    }

    private var appearance: some View {
        Group {
            HStack(spacing: 6) {
                ZStack {
                    TimelineView(.animation(minimumInterval: 1 / 12, paused: still)) { clock in
                        let t = clock.date.timeIntervalSinceReferenceDate
                        Group {
                            if library.hasArtwork {
                                CustomCharacterView(library: library, activity: "idle", time: t, still: still)
                            } else {
                                DefaultPixelPet(time: still ? 0 : t, activity: "idle", dog: neighbor == .dog, neighbor: neighbor)
                            }
                        }.scaleEffect(model.preferences.characterScale * 0.56)
                            .opacity(model.preferences.opacity)
                    }
                }.frame(width: 174, height: 165).allowsHitTesting(false)
                VStack(alignment: .leading, spacing: 10) {
                    Text("Companion name").font(.system(size: 13, weight: .semibold, design: .rounded))
                    TextField(library.hasArtwork ? "Little me" : neighbor.name, text: $model.preferences.nickname)
                        .textFieldStyle(.plain).font(.system(size: 16, weight: .bold, design: .rounded))
                        .padding(11).background(.white, in: RoundedRectangle(cornerRadius: 11)).accessibilityLabel("Nickname")
                        .onChange(of: model.preferences.nickname) { name in
                            if name.count > 24 { model.preferences.nickname = String(name.prefix(24)) }
                        }
                    Toggle("Show name on desktop", isOn: $model.preferences.showName).toggleStyle(.switch)
                        .controlSize(.small).font(.system(size: 12, weight: .medium))
                }.padding(.trailing, 28)
            }.frame(maxWidth: .infinity).background(LinearGradient(colors: [TinyPalette.lilac, TinyPalette.peach.opacity(0.72)], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 22))
            card("Display") {
                slider("Character size", $model.preferences.characterScale, range: 0.65...1.4)
                line
                slider("Opacity", $model.preferences.opacity, range: 0.4...1)
                line
                row("Accent color") {
                    HStack(spacing: 13) {
                        ForEach(AccentTheme.allCases) { theme in
                            Button { model.preferences.accent = theme } label: {
                                Circle().fill(theme.color).frame(width: 26, height: 26)
                                    .overlay { if model.preferences.accent == theme { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(.white) } }
                            }.buttonStyle(.plain).accessibilityLabel(theme.rawValue.capitalized)
                                .accessibilityAddTraits(model.preferences.accent == theme ? .isSelected : [])
                        }
                    }
                }
            }
            HStack(spacing: 12) {
                Button { model.homeSection = .neighbors } label: { Label("Find a pet", systemImage: "pawprint.fill") }.buttonStyle(SoftButton())
                Button { model.openStudio?() } label: { Label("Open Character Studio", systemImage: "paintbrush.pointed.fill") }.buttonStyle(SoftButton())
            }
        }
    }

    private var movement: some View {
        Group {
            CompanionWorld(model: model, library: library, neighbor: neighbor, personal: library.hasArtwork,
                           moment: .constant("walk-right"), interactive: false).frame(height: 176)
            card("Walks") {
                toggle("Wander gently", "Walks resume when you close the controls and move your pointer away.", $model.wandering)
                if model.wandering {
                    line
                    row("Distance") {
                        Picker("Distance", selection: $model.preferences.walkLength) {
                            ForEach(WalkLength.allCases) { Text($0.title).tag($0) }
                        }.labelsHidden().pickerStyle(.segmented).frame(width: 236)
                    }
                    line
                    slider("Walking speed", $model.preferences.walkSpeed, range: 15...55, step: 5)
                }
                line
                row("Try a walk", still ? "Motion is reduced." : !library.hasArtwork || (library.frames["walk-left"] != nil && library.frames["walk-right"] != nil) ? "Watch your companion cross the desktop." : "This character needs walking frames.") {
                    Button("Show a walk") { model.previewWalk?() }.buttonStyle(SoftButton())
                        .disabled(!available || still || model.isQuiet || (library.hasArtwork && (library.frames["walk-left"] == nil || library.frames["walk-right"] == nil)))
                }
            }
            card("At rest") {
                toggle("Little surprises", "Occasional silent stretches and curious glances.", $model.preferences.playfulMoments)
                line
                toggle("Reduce motion", systemStill ? "Your Mac already has Reduce Motion on." : "Pause wandering and use still poses.", $model.reduceMotion)
            }
        }
    }

    private var reactions: some View {
        Group {
            VStack(spacing: 9) {
                CompanionWorld(model: model, library: library, neighbor: neighbor, personal: library.hasArtwork,
                               moment: $moment, replay: replay).frame(height: 200)
                HStack(spacing: 6) {
                    ForEach([("wave", "Hi!"), ("giggle", "Giggle"), ("dragged", "Pickup"), ("landing", "Landing"), ("teary", "Tears"), ("sleep", "Sleep")], id: \.0) { item in
                        Button {
                            moment = item.0; replay += 1
                            model.sampleMoment(moment, pet: library.hasArtwork ? nil : neighbor)
                        } label: {
                            Text(item.1).font(.system(size: 13, weight: .semibold, design: .rounded))
                                .frame(maxWidth: .infinity).frame(height: 33)
                                .foregroundStyle(moment == item.0 ? .white : accent)
                                .background(moment == item.0 ? accent : accent.opacity(0.08), in: Capsule())
                        }.buttonStyle(.plain).accessibilityAddTraits(moment == item.0 ? .isSelected : [])
                    }
                }
            }.padding(9).background(.white, in: RoundedRectangle(cornerRadius: 26))
            card("On your desktop") {
                toggle("Gentle pats", "Move over your companion for a second to giggle. Rub back and forth for an extra wiggle.", $model.preferences.petting)
                line
                toggle("Playful landings", "Soft bounces for short drops. Tears only after a high fall.", $model.preferences.dropReactions)
                line
                toggle("Speech bubbles", "Reminder text always stays visible.", $model.preferences.idleBubbles)
                if model.preferences.idleBubbles {
                    line
                    row("Pickup message") {
                        TextField(CompanionPreferences.defaultPickup, text: $model.preferences.pickup).textFieldStyle(.roundedBorder).frame(width: 224)
                            .accessibilityLabel("Pickup message")
                    }
                }
            }
            HStack(spacing: 9) {
                Button("Try a giggle") { model.previewGiggle() }.disabled(model.isQuiet || !model.preferences.petting)
                Button("Lift & release") { model.previewLift?() }.disabled(still || !model.preferences.dropReactions)
                Button("Try bedtime") { model.act("sleep", text: "Zzz… ♡", seconds: 8); model.sleepySound(preview: true) }
            }.buttonStyle(SoftButton()).disabled(!available)
        }
    }

    private var selectedClip: Binding<String?> {
        library.activePet == nil ? $model.preferences.customSoundPath : $model.preferences.petSoundPath
    }

    private var sounds: some View {
        Group {
            SoundShelf(model: model)
            card("Hello") {
                toggle("Greeting on click", "Your companion waves even when the sound is off.", $model.greetingSound)
                if model.greetingSound {
                    line
                    if library.activePet == nil && selectedClip.wrappedValue == nil {
                        row("Character greeting", "Choose a voice or a little tune to preview it.") {
                            Picker("Character greeting", selection: $model.preferences.greetingTune) {
                                ForEach(GreetingTune.allCases, id: \.self) { tune in
                                    Text(tune.title).tag(tune)
                                }
                            }.labelsHidden().pickerStyle(.menu).frame(width: 162)
                                .onChange(of: model.preferences.greetingTune) { _ in model.speakGreeting?(.preview) }
                        }
                        line
                    }
                    row(selectedClip.wrappedValue == nil ? (library.activePet == nil ? "Greeting sound" : "Pet call") : "Your sound",
                        library.activePet == nil ? nil : "Saved separately from your character’s hello.") {
                        Button { model.speakGreeting?(.preview) } label: { Label("Play", systemImage: "play.fill") }
                            .disabled(!model.voiceAllowed || model.preferences.volume == 0)
                        Button("Choose sound…") { model.chooseSound?() }
                        if selectedClip.wrappedValue != nil {
                            Button("Use default") { selectedClip.wrappedValue = nil }
                        }
                    }
                }
            }
            card("Effects") {
                toggle("Tiny sound effects", "Pickups, landings and happy moments.", $model.preferences.interactionSounds)
                if model.preferences.interactionSounds {
                    line
                    toggle("Hover giggles", "While the pointer moves, hearts still float with sound off.", $model.preferences.hoverGiggles)
                    line
                    toggle("Reminder chimes", "A nudge when it’s time and a jingle when you finish.", $model.preferences.reminderChime)
                    line
                    toggle("Sleepy sounds", "A short hum as your companion falls asleep.", $model.preferences.sleepSounds)
                }
            }
            Link("Character voice by Kitty Jones", destination: URL(string: "https://kittyjones.itch.io/kittyjones-pack1")!)
                .font(.system(size: 12)).foregroundStyle(TinyPalette.muted).padding(.horizontal, 8)
        }
    }

    private var together: some View {
        Group {
            HStack(spacing: 14) {
                ForEach([BuiltinNeighbor.cat, .dog]) { friend in
                    let chosen = model.preferences.friendPet == friend.rawValue
                    Button { model.preferences.friendPet = friend.rawValue } label: {
                        VStack(spacing: 4) {
                            DefaultPixelPet(time: 0, activity: chosen ? "wave" : "idle", dog: friend == .dog)
                                .scaleEffect(0.61).frame(width: 156, height: 133)
                            Label(friend.name, systemImage: chosen ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(TinyPalette.ink)
                        }.frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(friend == .cat ? TinyPalette.peach : TinyPalette.lilac, in: RoundedRectangle(cornerRadius: 20))
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(chosen ? accent : .clear, lineWidth: 2))
                    }.buttonStyle(.plain).accessibilityAddTraits(chosen ? .isSelected : [])
                }
            }.padding(2)
            card("Desktop friend") {
                toggle("Invite a little friend", library.hasArtwork ? "Bring the selected pet onto your desktop with you." : "Uses your saved personal character alongside the selected pet.", Binding(get: { model.preferences.friendship }, set: { enabled in
                    if enabled && library.hasSavedArtwork { library.enabled = true }
                    model.preferences.friendship = enabled
                })).disabled(!library.hasSavedArtwork)
                if !library.hasSavedArtwork {
                    Button("Create a personal character first") { model.openStudio?() }.buttonStyle(SoftButton())
                } else if model.preferences.friendship {
                    line
                    toggle("Little games together", "Drag and throw the star ball for your pet to fetch.", $model.preferences.sharedPlay)
                    if model.preferences.sharedPlay {
                        line
                        row("Play together", model.friendshipStatus) {
                            Button("Toss a ball") { model.tossBall?() }
                            Button("High-five") { model.sharedHighFive?() }
                        }.buttonStyle(SoftButton()).disabled(!available || model.isQuiet || still || model.friendshipPlaying)
                    }
                }
            }
        }
    }

    private var quiet: some View {
        Group {
            CompanionWorld(model: model, library: library, neighbor: neighbor, personal: library.hasArtwork,
                           moment: .constant("sleep"), interactive: false).frame(height: 172)
            card("Take a pause") {
                row(model.quietUntil == nil ? "Quiet for 30 minutes" : "Temporary quiet time", "Pauses walks and sounds. Reminders still appear.") {
                    if model.quietUntil != nil {
                        Button("End pause") { model.quietUntil = nil }.buttonStyle(SoftButton())
                    } else {
                        Button("Start pause") { model.quietUntil = Date().addingTimeInterval(1800) }.buttonStyle(SoftButton())
                    }
                }
                line
                toggle("Mute during focus", "Work quietly while a focus timer is running.", $model.preferences.muteDuringFocus)
            }
            card("Daily schedule") {
                toggle("Quiet hours", "Choose when to pause sounds and wandering each day.", $model.preferences.quietHours)
                if model.preferences.quietHours {
                    line
                    row("From") { DatePicker("From", selection: timeBinding(\.quietStart), displayedComponents: .hourAndMinute).labelsHidden().fixedSize() }
                    line
                    row("Until") { DatePicker("Until", selection: timeBinding(\.quietEnd), displayedComponents: .hourAndMinute).labelsHidden().fixedSize() }
                    if model.preferences.quietStart == model.preferences.quietEnd {
                        Text("Choose different start and end times to activate quiet hours.").font(.callout).foregroundStyle(TinyPalette.muted)
                    }
                }
            }
        }
    }

    private var desktop: some View {
        Group {
            card("Window") {
                toggle("Show companion", "Hide or show your character on the desktop.", Binding(get: { model.companionVisible }, set: {
                    model.companionVisible = $0; model.visibilityChanged?()
                }))
                line
                toggle("Stay on top", "Keep your companion above other windows.", $model.preferences.keepAbove)
                line
                toggle("All desktops", "Bring your companion along when you switch Spaces.", $model.preferences.allDesktops)
            }
            card("Position") {
                row("Bring back my companion", "Return to the lower-right corner of this screen.") {
                    Button("Reset position") { model.resetPlacement?() }.buttonStyle(SoftButton())
                }
            }
        }
    }

    private var line: some View { Divider().opacity(0.55) }

    private func card<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.system(size: 16, weight: .bold, design: .rounded)).padding(.bottom, 6)
            content()
        }.padding(.horizontal, 20).padding(.top, 17).padding(.bottom, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(TinyPalette.ink.opacity(0.065)))
    }

    private func row<Control: View>(_ title: String, _ detail: String? = nil, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 13, weight: .semibold))
                if let detail {
                    Text(detail).font(.system(size: 12)).foregroundStyle(TinyPalette.muted).fixedSize(horizontal: false, vertical: true)
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
            control()
        }.frame(minHeight: 30).padding(.vertical, 10)
    }

    private func toggle(_ title: String, _ detail: String, _ binding: Binding<Bool>) -> some View {
        row(title, detail) { Toggle(title, isOn: binding).labelsHidden().toggleStyle(.switch) }
    }

    private func slider(_ label: String, _ binding: Binding<Double>, range: ClosedRange<Double>, step: Double = 0.05) -> some View {
        row(label) {
            Slider(value: binding, in: range, step: step).frame(width: 172).accessibilityLabel(label)
            Text(step < 1 ? "\(Int((binding.wrappedValue * 100).rounded()))%" : "\(Int(binding.wrappedValue))")
                .font(.system(size: 12, weight: .medium, design: .rounded)).monospacedDigit().frame(width: 42)
        }
    }

    private func timeBinding(_ key: WritableKeyPath<CompanionPreferences, Int>) -> Binding<Date> {
        Binding(get: {
            let minutes = model.preferences[keyPath: key]
            return Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
        }, set: {
            model.preferences[keyPath: key] = Calendar.current.component(.hour, from: $0) * 60 + Calendar.current.component(.minute, from: $0)
        })
    }
}
