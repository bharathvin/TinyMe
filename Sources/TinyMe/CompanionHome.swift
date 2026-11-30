import SwiftUI
import RoutineCore

enum HomeSection: String, CaseIterable { case neighbors, reminders, settings }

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
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Text("♡").font(.system(size: 28, weight: .bold)).foregroundStyle(model.preferences.accent.color)
                    Text("TinyMe").font(.system(size: 22, weight: .bold, design: .rounded))
                }.padding(.bottom, 24)
                navigation("Little Neighbors", symbol: "square.grid.2x2", section: .neighbors)
                navigation("Reminders", symbol: "calendar.badge.clock", section: .reminders)
                navigation("Settings", symbol: "slider.horizontal.3", section: .settings)
                Spacer()
                Button { model.openStudio?() } label: {
                    Label("Create a character", systemImage: "sparkles")
                        .font(.system(size: 12, weight: .medium))
                }.buttonStyle(.plain)
                Text("Your day, with a\nlittle company.").font(.system(size: 11, design: .rounded))
                    .foregroundStyle(.secondary).lineSpacing(4).padding(.top, 14)
            }
            .padding(20).frame(width: 210).frame(maxHeight: .infinity)
            .background(Color(red: 0.97, green: 0.95, blue: 0.98))
            Rectangle().fill(.black.opacity(0.05)).frame(width: 1)
            Group {
                if model.homeSection == .neighbors { NeighborCollectionView(model: model, library: library) }
                else if model.homeSection == .reminders { RoutineView(model: model) }
                else { CompanionSettingsView(model: model, library: library) }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .foregroundStyle(Color(red: 0.33, green: 0.26, blue: 0.39))
        .tint(model.preferences.accent.color).environment(\.colorScheme, .light)
        .alert("That setting couldn't be updated", isPresented: Binding(get: { model.settingsError != nil }, set: { if !$0 { model.settingsError = nil } })) {
            Button("OK") { model.settingsError = nil }
        } message: { Text(model.settingsError ?? "") }
    }

    private func navigation(_ title: String, symbol: String, section: HomeSection) -> some View {
        Button { model.homeSection = section } label: {
            Label(title, systemImage: symbol).font(.system(size: 14, weight: .semibold, design: .rounded))
                .frame(maxWidth: .infinity, alignment: .leading).padding(13)
                .background(model.homeSection == section ? model.preferences.accent.color.opacity(0.14) : .clear,
                            in: RoundedRectangle(cornerRadius: 13))
        }.buttonStyle(.plain)
    }
}

private enum SettingsTab: String, CaseIterable, Identifiable {
    case look = "Appearance", habits = "Behavior", sound = "Sounds", together = "Together", more = "More"
    var id: String { rawValue }
}
struct CompanionSettingsView: View {
    @ObservedObject var model: CompanionModel
    @ObservedObject var library: CharacterLibrary
    @State private var tab: SettingsTab = .look
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("Settings").font(.system(size: 28, weight: .bold, design: .rounded))
                    Text("A few little things, just your way. Changes save automatically.").font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Picker("Settings category", selection: $tab) {
                    ForEach(SettingsTab.allCases) { Text($0.rawValue).tag($0) }
                }.pickerStyle(.segmented).labelsHidden()
            }.padding(28)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                if tab == .look {
                    section("Appearance", symbol: "paintpalette") {
                        row("Nickname", detail: "A name for your desktop companion.") {
                            TextField("TinyMe", text: $model.preferences.nickname).textFieldStyle(.roundedBorder).frame(width: 200).accessibilityLabel("Nickname")
                        }
                        row("Size", detail: "Character size on your desktop.") {
                            slider($model.preferences.characterScale, range: 0.65...1.4, step: 0.05, text: "\(Int(model.preferences.characterScale * 100))%", label: "Character size")
                        }
                        row("Opacity", detail: "Make the character more transparent.") {
                            slider($model.preferences.opacity, range: 0.4...1, step: 0.05, text: "\(Int(model.preferences.opacity * 100))%", label: "Character opacity")
                        }
                        row("Accent color", detail: "Buttons and highlights.") {
                            HStack(spacing: 12) {
                                ForEach(AccentTheme.allCases) { theme in
                                    Button { model.preferences.accent = theme } label: {
                                        Circle().fill(theme.color).frame(width: 24, height: 24)
                                            .overlay { if model.preferences.accent == theme { Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white) } }
                                    }.buttonStyle(.plain).accessibilityLabel(theme.rawValue.capitalized)
                                }
                            }
                        }
                    }
                }
                if tab == .habits {
                    section("Movement & reactions", symbol: "figure.walk") {
                        toggle("Wander gently", detail: "Calm walks with long rests. Stops near your pointer.", binding: $model.wandering)
                        row("Walk length", detail: "People and pets share the same roaming setting.") {
                            Picker("Walk length", selection: $model.preferences.walkLength) {
                                ForEach(WalkLength.allCases) { Text($0.title).tag($0) }
                            }.labelsHidden().frame(width: 160)
                        }
                        row("See a walk", detail: "Watch a walk now without waiting for the next quiet interval.") {
                            Button("Show a walk") { model.previewWalk?() }
                                .disabled(model.currentReminder != nil || model.focusEnd != nil || model.reduceMotion || model.isQuiet)
                        }
                        toggle("Gentle pats", detail: "Rub the pointer back and forth over the character for a happy wiggle and tiny giggle. No clicking needed.", binding: $model.preferences.petting)
                        row("A little affection", detail: "Hover for one second for cuddly giggles and hearts. Move away to stop, or click for a wave.") {
                            Button("Try a giggle") { model.petted(preview: true) }.disabled(model.currentReminder != nil || model.focusEnd != nil || model.isQuiet || !model.preferences.petting)
                        }
                        toggle("Little surprises", detail: "An occasional curious glance, tiny stretch or happy wiggle. Silent, with plenty of quiet time.", binding: $model.preferences.playfulMoments)
                        row("Walking speed", detail: "From unhurried to a little more playful.") {
                            slider($model.preferences.walkSpeed, range: 15...55, step: 5, text: "\(Int(model.preferences.walkSpeed))", label: "Walking speed")
                        }
                        toggle("Reduce motion", detail: "Use still poses and stop wandering. Also respects Mac Reduce Motion.", binding: $model.reduceMotion)
                    }
                }
                if tab == .together {
                    section("Together time", symbol: "heart.circle") {
                        toggle("Invite a little friend", detail: "Off by default. Pair your current character with a cat or dog. Turning this off returns to one companion.", binding: Binding(get: { model.preferences.friendship }, set: { enabled in
                            if enabled && library.hasSavedArtwork { library.enabled = true }
                            model.preferences.friendship = enabled
                        }))
                        if model.preferences.friendship {
                            row("Your little friend", detail: "A built-in pixel pet. Your current character stays yours.") {
                                Picker("Friend pet", selection: $model.preferences.friendPet) {
                                    Text("Little dog").tag("dog"); Text("Little cat").tag("cat")
                                }.labelsHidden().frame(width: 160)
                            }
                            toggle("Little games together", detail: "A throwable ball, fetching and occasional shared happy moments. Pauses for focus, reminders and quiet time.", binding: $model.preferences.sharedPlay)
                            HStack {
                                Button("Toss a ball") { model.tossBall?() }
                                Button("High-five together") { model.sharedHighFive?() }
                            }.disabled(!model.preferences.sharedPlay || model.isQuiet || model.currentReminder != nil || model.focusEnd != nil || model.reduceMotion)
                            Text(model.friendshipStatus).font(.system(size: 11)).foregroundStyle(.secondary)
                            Text("Drag the little ball on your desktop and release to throw. Your pet brings it back. Both friends stay on the current display.")
                                .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                if tab == .sound {
                    section("Sounds & little words", symbol: "bubble.left.and.text.bubble.right") {
                        toggle("Tiny sound effects", detail: "Original soft chirps for pickup, landings, tiny tears and happy giggles. Respects quiet time and Quiet focus.", binding: $model.preferences.interactionSounds)
                        toggle("Sleepy sounds", detail: "One soft sleepy hum at bedtime. No looping snoring; quiet time and focus still apply.", binding: $model.preferences.sleepSounds)
                        row("A cozy moment", detail: "Try the bed, breathing and little zzz.") {
                            Button("Try bedtime") { model.act("sleep", text: "Zzz… ♡", seconds: 8); model.sleepySound(preview: true) }
                                .disabled(model.currentReminder != nil || model.focusEnd != nil || model.isDragging || model.isFalling)
                        }
                        toggle("Playful landings", detail: "Release to fall to the desktop floor. Only drops from above half the display bring tiny tears. Reduced Motion settles immediately.", binding: $model.preferences.dropReactions)
                        row("A little gravity", detail: "Watch a pickup and release back to the desktop floor.") {
                            Button("Lift & release") { model.previewLift?() }
                                .disabled(model.currentReminder != nil || model.focusEnd != nil || model.isDragging || model.isFalling || model.reduceMotion)
                        }
                        row("Try a little reaction", detail: "Preview the expressions without moving your companion.") {
                            HStack {
                                Button("Soft landing") { model.finishLanding(high: false) }
                                Button("Tiny tears") { model.finishLanding(high: true) }
                            }.disabled(model.currentReminder != nil || model.isDragging || model.isFalling || !model.preferences.dropReactions)
                        }
                        row("Hear a tiny chirp", detail: "Uses your volume and quiet settings.") {
                            Button("Try chirp") { model.interactionSound?(.pickup) }
                        }
                        toggle("Speech bubbles", detail: "Clicked greetings and picked-up bubbles. Reminder text always stays on.", binding: $model.preferences.idleBubbles)
                        row("Greeting", detail: "Your greeting bubble. Leave blank for quiet.") {
                            TextField("Hey 👋", text: $model.preferences.greeting).textFieldStyle(.roundedBorder).frame(width: 200).accessibilityLabel("Greeting bubble")
                        }
                        row("Pickup message", detail: "Something playful while you drag the character.") {
                            TextField("Eep! ✧", text: $model.preferences.pickup).textFieldStyle(.roundedBorder).frame(width: 200).accessibilityLabel("Picked-up bubble")
                        }
                        toggle("Greeting on click", detail: "Say your greeting only when you click the companion. Never during idle walks or reminders.", binding: $model.greetingSound)
                        row("Volume", detail: "Greeting and tiny sound effects volume.") {
                            slider($model.preferences.volume, range: 0...1, step: 0.05, text: "\(Int(model.preferences.volume * 100))%", label: "Sound volume")
                        }
                        row("Greeting sound", detail: model.preferences.customSoundPath == nil ? "A soft hey using the Mac’s voice." : "Your personal sound is selected.") {
                            HStack {
                                Button("Play") { model.speakGreeting?(.preview) }
                                Button("Choose sound…") { model.chooseSound?() }
                            }.buttonStyle(.bordered)
                        }
                        if model.preferences.customSoundPath != nil {
                            Button("Use the Mac’s voice instead") { model.preferences.customSoundPath = nil }.font(.caption).buttonStyle(.borderless)
                        }
                    }
                }
                if tab == .more {
                    section("Quiet time", symbol: "moon.stars") {
                        toggle("Quiet focus", detail: "Mute greetings while a focus timer is running. Your work animation continues.", binding: $model.preferences.muteDuringFocus)
                        toggle("Quiet hours", detail: "Pause wandering and sounds on a schedule. Reminder bubbles still appear.", binding: $model.preferences.quietHours)
                        if model.preferences.quietHours {
                            HStack(spacing: 24) {
                                DatePicker("From", selection: timeBinding(\.quietStart), displayedComponents: .hourAndMinute)
                                DatePicker("Until", selection: timeBinding(\.quietEnd), displayedComponents: .hourAndMinute)
                            }.font(.system(size: 12))
                        }
                        HStack {
                            if let until = model.quietUntil {
                                Text("Quiet until \(until.formatted(date: .omitted, time: .shortened))").font(.caption)
                                Spacer()
                                Button("Resume now") { model.quietUntil = nil }
                            } else {
                                Text("Need a little stillness?").font(.system(size: 12))
                                Spacer()
                                Button("Quiet for 30 minutes") { model.quietUntil = Date().addingTimeInterval(30 * 60) }
                            }
                        }.padding(.top, 8)
                    }
                }
                if tab == .more {
                    section("Reminders", symbol: "bell.badge") {
                        row("A little later", detail: "Default snooze length for every reminder.") {
                            Picker("Snooze length", selection: $model.preferences.snoozeMinutes) {
                                ForEach([5, 10, 15, 30], id: \.self) { Text("\($0) minutes").tag($0) }
                            }.labelsHidden().frame(width: 160)
                        }
                        row("See a nudge", detail: "Try a water reminder with the real bubble and actions.") {
                            Button("Try reminder") { model.demoReminder() }.buttonStyle(.bordered)
                        }
                    }
                }
                if tab == .more {
                    section("Desktop", symbol: "macwindow") {
                        toggle("Stay on top", detail: "Keep the companion above ordinary windows.", binding: $model.preferences.keepAbove)
                        toggle("All desktops", detail: "Show TinyMe across your Mac’s Spaces.", binding: $model.preferences.allDesktops)
                        toggle("Name tag", detail: "Show the nickname above the character.", binding: $model.preferences.showName)
                        row("Visibility", detail: "Hide or show the desktop companion.") {
                            Toggle("Show companion", isOn: Binding(get: { model.companionVisible }, set: {
                                model.companionVisible = $0; model.visibilityChanged?()
                            })).labelsHidden().toggleStyle(.switch)
                        }
                        HStack {
                            Button("Reset position") { model.resetPlacement?() }
                            Spacer()
                            Button("Open Character Studio") { model.openStudio?() }
                        }.font(.system(size: 12)).padding(.top, 8)
                    }
                }
                Label("Saved on this Mac.", systemImage: "lock")
                    .font(.system(size: 10)).foregroundStyle(.secondary).padding(.vertical, 8)
                }.padding(.horizontal, 28).padding(.bottom, 24)
            }.id(tab)
        }.background(Color(red: 0.99, green: 0.98, blue: 0.95))
    }

    private func section<Content: View>(_ title: String, symbol: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: symbol).font(.system(size: 16, weight: .bold, design: .rounded))
            content()
        }.padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(.black.opacity(0.04)))
    }
    private func row<Control: View>(_ title: String, detail: String, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(detail).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }.frame(maxWidth: .infinity, alignment: .leading)
            control()
        }.padding(.vertical, 7)
    }
    private func toggle(_ title: String, detail: String, binding: Binding<Bool>) -> some View {
        row(title, detail: detail) { Toggle(title, isOn: binding).labelsHidden().toggleStyle(.switch) }
    }
    private func slider(_ binding: Binding<Double>, range: ClosedRange<Double>, step: Double, text: String, label: String) -> some View {
        HStack(spacing: 8) {
            Slider(value: binding, in: range, step: step).frame(width: 135).accessibilityLabel(label)
            Text(text).font(.system(size: 11, design: .rounded)).monospacedDigit().frame(width: 36)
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
