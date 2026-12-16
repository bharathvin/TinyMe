import SwiftUI
import RoutineCore

struct RoutineView: View {
    @ObservedObject var model: CompanionModel
    @ObservedObject var library: CharacterLibrary
    @State private var editing: RoutineReminder?
    @State private var reviewing = false
    @State private var showingOptions = false
    private let plum = Color(red: 0.39, green: 0.28, blue: 0.47)
    private var sorted: [RoutineReminder] {
        model.routine.reminders.sorted {
            if $0.enabled != $1.enabled { return $0.enabled }
            return $0.hour * 60 + $0.minute < $1.hour * 60 + $1.minute
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Reminders").font(.system(size: 29, weight: .bold, design: .rounded))
                    Text("Choose a time and a gesture for each reminder.")
                        .font(.system(size: 13)).foregroundStyle(.secondary)
                }
                Spacer()
                Button { showingOptions.toggle() } label: {
                    Label("Options", systemImage: "slider.horizontal.3")
                }.buttonStyle(SoftButton()).popover(isPresented: $showingOptions) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Reminder options").font(.system(size: 18, weight: .bold, design: .rounded))
                        Picker("Snooze for", selection: $model.preferences.snoozeMinutes) {
                            ForEach([5, 10, 15, 30], id: \.self) { Text("\($0) minutes").tag($0) }
                        }
                        Toggle("Reminder chimes", isOn: $model.preferences.reminderChime).toggleStyle(.switch)
                            .disabled(!model.preferences.interactionSounds)
                        if !model.preferences.interactionSounds {
                            Text("Enable Tiny sound effects in Sounds to hear chimes.").font(.caption)
                        }
                        Divider()
                        Button("Try a water reminder") { showingOptions = false; model.demoReminder() }
                            .disabled(model.currentReminder != nil || !model.companionVisible || model.focusEnd != nil)
                    }.padding(20).frame(width: 292).tint(model.preferences.accent.color)
                }
                Button { editing = RoutineReminder(title: "", kind: .water, hour: 10, minute: 30) } label: {
                    Label("Add reminder", systemImage: "plus")
                }.buttonStyle(SoftButton(fill: model.preferences.accent.color, ink: .white, prominent: true))
            }.padding(28)

            if !model.routine.pending.isEmpty {
                Button { reviewing.toggle() } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "tray.full.fill")
                        Text("Waiting for you (\(model.routine.pending.count))")
                        Spacer()
                        Text(reviewing ? "Back to schedule" : "Review")
                        Image(systemName: "chevron.right").rotationEffect(.degrees(reviewing ? 90 : 0))
                    }.font(.system(size: 13, weight: .semibold, design: .rounded)).padding(14)
                        .background(TinyPalette.lilac, in: RoundedRectangle(cornerRadius: 15))
                }.buttonStyle(.plain).padding(.horizontal, 28).padding(.bottom, 8)
            }
            if reviewing && !model.routine.pending.isEmpty {
                ScrollView {
                    LazyVStack(spacing: 9) {
                        ForEach(model.routine.pending.reversed()) { item in
                            HStack(spacing: 13) {
                                reminderIcon(item.kind)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(item.title).font(.system(size: 14, weight: .semibold, design: .rounded))
                                    Text(item.due.formatted(date: .abbreviated, time: .shortened))
                                        .font(.system(size: 12)).foregroundStyle(TinyPalette.muted)
                                }
                                Spacer()
                                Button("Dismiss") { model.resolve(item.id) }.buttonStyle(.borderless)
                                Button("Done") { model.resolve(item.id, celebrate: true) }.buttonStyle(.bordered)
                            }.padding(14).background(.white, in: RoundedRectangle(cornerRadius: 16))
                        }
                    }.padding(.horizontal, 28).padding(.vertical, 10)
                }
            } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    if sorted.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "sun.max").font(.system(size: 36)).foregroundStyle(.orange)
                            Text("Make room for little good things.").font(.system(size: 18, weight: .semibold, design: .rounded))
                            Text("Add your first reminder to begin.").foregroundStyle(.secondary)
                        }.frame(maxWidth: .infinity).padding(50)
                    }
                    ForEach(sorted) { reminder in
                        if reminder.id == sorted.first(where: { !$0.enabled })?.id {
                            sectionLabel("PAUSED & IDEAS TO TRY")
                        } else if reminder.id == sorted.first?.id {
                            sectionLabel("YOUR DAILY RHYTHM")
                        }
                        HStack(spacing: 16) {
                            reminderIcon(reminder.kind)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(reminder.title).font(.system(size: 15, weight: .semibold, design: .rounded)).lineLimit(2)
                                Text(daysText(reminder.weekdays)).font(.system(size: 11)).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 8)
                            Text(timeText(reminder)).font(.system(size: 15, weight: .medium, design: .rounded)).monospacedDigit()
                            Toggle("Enable \(reminder.title)", isOn: Binding(get: {
                                model.routine.reminders.first(where: { $0.id == reminder.id })?.enabled ?? false
                            }, set: { _ in model.toggleReminder(reminder) }))
                                .labelsHidden().toggleStyle(.switch)
                            Button { editing = reminder } label: { Image(systemName: "pencil") }
                                .buttonStyle(.borderless).help("Edit reminder").accessibilityLabel("Edit \(reminder.title)")
                        }
                        .padding(16)
                        .background(.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 21))
                        .overlay(RoundedRectangle(cornerRadius: 21).stroke(plum.opacity(0.06)))
                    }
                }.padding(.horizontal, 28).padding(.bottom, 22)
            }

            }
            HStack {
                Label("Local time", systemImage: "clock")
                Spacer()
                Text("TinyMe needs to be open to remind you.")
            }.font(.system(size: 11)).foregroundStyle(.secondary).padding(20)
                .background(.white.opacity(0.5))
        }
        .onChange(of: model.routine.pending.isEmpty) { empty in if empty { reviewing = false } }
        .foregroundStyle(TinyPalette.ink)
        .background(TinyPalette.ivory)
        .tint(model.preferences.accent.color)
        .environment(\.colorScheme, .light)
        .sheet(item: $editing) { reminder in
            ReminderEditor(model: model, library: library, reminder: reminder)
        }
    }

    private func reminderIcon(_ kind: ReminderKind) -> some View {
        let color: Color
        switch kind {
        case .meal, .stretch: color = Color(red: 0.82, green: 0.43, blue: 0.16)
        case .water, .work: color = Color(red: 0.20, green: 0.52, blue: 0.76)
        case .read, .exercise: color = Color(red: 0.17, green: 0.53, blue: 0.39)
        case .sleep, .task, .goodbye: color = model.preferences.accent.color
        }
        return Image(systemName: kind.symbol).font(.system(size: 18)).foregroundStyle(color)
            .frame(width: 43, height: 43).background(color.opacity(0.13), in: RoundedRectangle(cornerRadius: 15))
    }
    private func sectionLabel(_ title: String) -> some View {
        Text(title).font(.system(size: 10, weight: .bold, design: .rounded)).tracking(1.5)
            .foregroundStyle(plum.opacity(0.55)).frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 12).padding(.bottom, 4)
    }

    private func timeText(_ reminder: RoutineReminder) -> String {
        let date = Calendar.current.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: reminder.hour, minute: reminder.minute)) ?? Date()
        return date.formatted(date: .omitted, time: .shortened)
    }

    private func daysText(_ days: Set<Int>) -> String {
        if days == Set(1...7) { return "Every day" }
        if days == Set(2...6) { return "Weekdays" }
        if days == Set([1, 7]) { return "Weekends" }
        return [2, 3, 4, 5, 6, 7, 1].filter { days.contains($0) }
            .map { Calendar.current.shortWeekdaySymbols[$0 - 1] }.joined(separator: " · ")
    }
}

private struct ReminderEditor: View {
    @ObservedObject var model: CompanionModel
    @ObservedObject var library: CharacterLibrary
    @AppStorage("defaultPet") private var pet = "cat"
    @State var reminder: RoutineReminder
    @Environment(\.dismiss) var dismiss
    @State private var confirmDelete = false
    private var time: Binding<Date> {
        Binding(get: {
            Calendar.current.date(bySettingHour: reminder.hour, minute: reminder.minute, second: 0, of: Date()) ?? Date()
        }, set: { date in
            reminder.hour = Calendar.current.component(.hour, from: date)
            reminder.minute = Calendar.current.component(.minute, from: date)
        })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text(model.routine.reminders.contains { $0.id == reminder.id } ? "Edit reminder" : "New reminder")
                .font(.system(size: 23, weight: .bold, design: .rounded))
            CompanionWorld(model: model, library: library, neighbor: BuiltinNeighbor.saved(pet),
                personal: library.hasArtwork, moment: .constant(reminder.kind.activity), interactive: false)
                .frame(height: 148)
                .overlay(alignment: .topLeading) {
                    Label(time.wrappedValue.formatted(date: .omitted, time: .shortened), systemImage: reminder.kind.symbol)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .padding(.horizontal, 10).padding(.vertical, 6).background(.white.opacity(0.94), in: Capsule()).padding(12)
                }
            TextField("What would you like to remember?", text: $reminder.title).textFieldStyle(.plain)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .padding(12).background(.white, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(TinyPalette.ink.opacity(0.09)))
                .accessibilityLabel("Reminder title")
            HStack {
                Picker("Animation", selection: $reminder.kind) {
                    ForEach(ReminderKind.allCases) { kind in Label(kind.title, systemImage: kind.symbol).tag(kind) }
                }
                Button("Try on desktop") { model.preview(reminder.kind) }.buttonStyle(.bordered)
                    .disabled(!model.companionVisible || model.currentReminder != nil || model.focusEnd != nil || model.isDragging || model.isFalling)
            }
            DatePicker("Remind me at", selection: time, displayedComponents: .hourAndMinute)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Repeat").fontWeight(.medium)
                    Spacer()
                    Button("Every day") { reminder.weekdays = Set(1...7) }
                    Button("Weekdays") { reminder.weekdays = Set(2...6) }
                }.font(.system(size: 12))
                HStack(spacing: 8) {
                    ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { day in
                        Button {
                            if reminder.weekdays.contains(day) { reminder.weekdays.remove(day) }
                            else { reminder.weekdays.insert(day) }
                        } label: {
                            Text(Calendar.current.shortWeekdaySymbols[day - 1])
                                .font(.system(size: 11, weight: .semibold))
                                .frame(maxWidth: .infinity).padding(.vertical, 10)
                                .background(reminder.weekdays.contains(day) ? model.preferences.accent.color.opacity(0.16) : Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
                        }.buttonStyle(.plain)
                            .accessibilityLabel(Calendar.current.weekdaySymbols[day - 1])
                            .accessibilityValue(reminder.weekdays.contains(day) ? "Selected" : "Not selected")
                    }
                }
            }
            Toggle("Reminder enabled", isOn: $reminder.enabled)
            Text("Missed reminders move to Waiting for you after an hour.")
                .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                if model.routine.reminders.contains(where: { $0.id == reminder.id }) {
                    Button("Delete", role: .destructive) { confirmDelete = true }
                }
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save reminder") { model.upsert(reminder); dismiss() }
                    .buttonStyle(SoftButton(fill: model.preferences.accent.color, ink: .white, prominent: true)).keyboardShortcut(.defaultAction)
                    .disabled(reminder.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || reminder.weekdays.isEmpty)
            }
        }
        .padding(24).frame(width: 470)
        .background(TinyPalette.ivory).foregroundStyle(TinyPalette.ink).environment(\.colorScheme, .light)
        .tint(model.preferences.accent.color)
        .onChange(of: reminder.kind) { kind in
            if reminder.title.isEmpty || ReminderKind.allCases.contains(where: { $0.title == reminder.title }) { reminder.title = kind.title }
        }
        .confirmationDialog("Delete this reminder?", isPresented: $confirmDelete) {
            Button("Delete reminder", role: .destructive) { model.deleteReminder(reminder.id); dismiss() }
        }
    }
}
