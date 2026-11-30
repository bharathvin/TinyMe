import SwiftUI
import RoutineCore

struct RoutineView: View {
    @ObservedObject var model: CompanionModel
    @State private var editing: RoutineReminder?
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
                    Text("YOUR DAY, WITH A LITTLE COMPANY").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(2).foregroundStyle(plum.opacity(0.6))
                    Text("Small rituals. A lovely day.").font(.system(size: 29, weight: .bold, design: .rounded))
                    Text("Choose a time. TinyMe brings the gentle nudge.")
                        .font(.system(size: 13)).foregroundStyle(.secondary)
                }
                Spacer()
                Button { editing = RoutineReminder(title: "", kind: .water, hour: 10, minute: 30) } label: {
                    Label("Add reminder", systemImage: "plus")
                }.buttonStyle(.borderedProminent).controlSize(.large)
            }.padding(28)

            HStack(spacing: 8) {
                Image(systemName: "clock")
                Text("Times follow this Mac’s time zone. Paused reminders stay quiet.")
                Spacer()
            }.font(.system(size: 11)).foregroundStyle(plum.opacity(0.8))
                .padding(.horizontal, 28).padding(.bottom, 18)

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
                            Image(systemName: reminder.kind.symbol)
                                .font(.system(size: 21)).foregroundStyle(plum)
                                .frame(width: 48, height: 48)
                                .background(Color(red: 0.92, green: 0.87, blue: 0.97), in: RoundedRectangle(cornerRadius: 17))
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

            HStack {
                Label("Gentle reminders. Never guilt.", systemImage: "heart")
                Spacer()
                Text("TinyMe needs to be open to remind you.")
            }.font(.system(size: 11)).foregroundStyle(.secondary).padding(20)
                .background(.white.opacity(0.5))
        }
        .foregroundStyle(plum)
        .background(Color(red: 0.98, green: 0.96, blue: 0.93))
        .tint(model.preferences.accent.color)
        .environment(\.colorScheme, .light)
        .sheet(item: $editing) { reminder in
            ReminderEditor(model: model, reminder: reminder)
        }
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
        VStack(alignment: .leading, spacing: 20) {
            Text("A little moment for you").font(.system(size: 24, weight: .bold, design: .rounded))
            TextField("What would you like to remember?", text: $reminder.title).textFieldStyle(.roundedBorder)
                .accessibilityLabel("Reminder title")
            HStack {
                Picker("Animation", selection: $reminder.kind) {
                    ForEach(ReminderKind.allCases) { kind in Label(kind.title, systemImage: kind.symbol).tag(kind) }
                }
                Button("Preview") { model.preview(reminder.kind) }.buttonStyle(.bordered)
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
                                .background(reminder.weekdays.contains(day) ? Color.purple.opacity(0.16) : Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
                        }.buttonStyle(.plain)
                            .accessibilityLabel(Calendar.current.weekdaySymbols[day - 1])
                            .accessibilityValue(reminder.weekdays.contains(day) ? "Selected" : "Not selected")
                    }
                }
            }
            Toggle("Reminder enabled", isOn: $reminder.enabled)
            Text("Saving schedules the next matching time. While you’re away, TinyMe keeps up to one day of missed reminders for your return.")
                .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                if model.routine.reminders.contains(where: { $0.id == reminder.id }) {
                    Button("Delete", role: .destructive) { confirmDelete = true }
                }
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save reminder") { model.upsert(reminder); dismiss() }
                    .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                    .disabled(reminder.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || reminder.weekdays.isEmpty)
            }
        }
        .padding(28).frame(width: 460)
        .background(Color(red: 0.99, green: 0.97, blue: 0.94))
        .tint(model.preferences.accent.color)
        .onChange(of: reminder.kind) { kind in
            if reminder.title.isEmpty || ReminderKind.allCases.contains(where: { $0.title == reminder.title }) { reminder.title = kind.title }
        }
        .confirmationDialog("Delete this reminder?", isPresented: $confirmDelete) {
            Button("Delete reminder", role: .destructive) { model.deleteReminder(reminder.id); dismiss() }
        }
    }
}
