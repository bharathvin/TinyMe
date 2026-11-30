import AppKit
import SwiftUI
import Combine
import RoutineCore

@main
enum TinyMeApp {
    @MainActor static func main() {
        let app = NSApplication.shared
        // Optional local import. Personal routine files are never bundled with the app.
        let arguments = CommandLine.arguments
        if let index = arguments.firstIndex(of: "--import-routine"), arguments.indices.contains(index + 1) {
            do {
                let data = try Data(contentsOf: URL(fileURLWithPath: arguments[index + 1]))
                let imported = try JSONDecoder().decode([RoutineReminder].self, from: data)
                guard imported.allSatisfy({ !$0.title.isEmpty && (0...23).contains($0.hour) && (0...59).contains($0.minute) && !$0.weekdays.isEmpty && $0.weekdays.isSubset(of: Set(1...7)) }) else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                let saved = UserDefaults.standard.data(forKey: "routine.v1")
                var routine = saved.flatMap { try? JSONDecoder().decode(RoutineState.self, from: $0) } ?? RoutineState()
                for var value in imported {
                    value.updatedAt = Date()
                    if let existing = routine.reminders.firstIndex(where: { $0.id == value.id }) { routine.reminders[existing] = value }
                    else { routine.reminders.append(value) }
                }
                UserDefaults.standard.set(try JSONEncoder().encode(routine), forKey: "routine.v1")
            } catch {
                let alert = NSAlert(); alert.messageText = "This routine couldn't be imported."
                alert.informativeText = "Your existing reminders are unchanged. Check the file and try again."
                alert.runModal()
            }
        }
        let delegate = AppDelegate()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class CompanionModel: ObservableObject {
    @Published var dashboard = false
    @Published var message: String? = "Hello, little world. ♡"
    @Published var activity = "idle"
    @Published var focusEnd: Date?
    @Published var remaining = 0
    @Published var pausedRemaining: Int?
    var hasFocus: Bool { focusEnd != nil || pausedRemaining != nil }
    @Published var waterDue: Date?
    @Published var routine: RoutineState
    var openRoutine: (() -> Void)?
    var openStudio: (() -> Void)?
    var currentReminder: ReminderMoment? { routine.pending.first }
    var waitingCount: Int { routine.pending.count }
    @Published var reduceMotion: Bool {
        didSet { UserDefaults.standard.set(reduceMotion, forKey: "reduceMotion") }
    }
    @Published var sweater: Int {
        didSet { UserDefaults.standard.set(sweater, forKey: "sweater") }
    }
    private var clock: AnyCancellable?
    private var actionEnds: Date?

    init() {
        reduceMotion = UserDefaults.standard.bool(forKey: "reduceMotion")
        sweater = UserDefaults.standard.integer(forKey: "sweater")
        if let data = UserDefaults.standard.data(forKey: "routine.v1"),
           let saved = try? JSONDecoder().decode(RoutineState.self, from: data) {
            routine = saved
        } else { routine = RoutineState() }
        waterDue = UserDefaults.standard.object(forKey: "waterDue") as? Date
        focusEnd = UserDefaults.standard.object(forKey: "focusEnd") as? Date
        if focusEnd == nil, let paused = UserDefaults.standard.object(forKey: "pausedFocus") as? Int, paused > 0 {
            pausedRemaining = paused
            remaining = paused
        }
        actionEnds = Date().addingTimeInterval(5)
        tick()
        clock = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
            .sink { [weak self] _ in self?.tick() }
    }

    func tick() {
        let now = Date()
        let oldPending = routine.pending
        let oldSnoozed = routine.snoozed
        routine.evaluate(now: now)
        if oldPending.isEmpty && !routine.pending.isEmpty { dashboard = false }
        if oldPending != routine.pending || oldSnoozed != routine.snoozed || Int(now.timeIntervalSince1970) % 30 == 0 {
            saveRoutine()
        }
        if let end = focusEnd {
            remaining = max(0, Int(ceil(end.timeIntervalSince(now))))
            if remaining == 0 {
                focusEnd = nil
                UserDefaults.standard.removeObject(forKey: "focusEnd")
                if currentReminder == nil { act("celebrate", text: "Lovely work. Time for a little stretch!", seconds: 12) }
            } else if actionEnds == nil && currentReminder == nil { activity = "focus" }
        }
        // A persisted due date is consumed once, including after sleep or relaunch.
        if let due = waterDue, due <= now {
            waterDue = nil
            UserDefaults.standard.removeObject(forKey: "waterDue")
            routine.pending.append(ReminderMoment(title: "A little water break?", kind: .water, due: now))
            saveRoutine()
        }
        if let current = currentReminder {
            activity = current.kind.activity
            message = current.title
            actionEnds = nil
        } else if let end = actionEnds, end <= now {
            actionEnds = nil
            activity = focusEnd == nil ? "idle" : "focus"
            message = nil
        }
    }

    func act(_ name: String, text: String, seconds: Double = 5) {
        guard currentReminder == nil else { return }
        activity = name
        message = text
        actionEnds = Date().addingTimeInterval(seconds)
    }

    func saveRoutine() {
        if let data = try? JSONEncoder().encode(routine) { UserDefaults.standard.set(data, forKey: "routine.v1") }
    }

    func upsert(_ reminder: RoutineReminder) {
        var value = reminder
        value.title = value.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.title.isEmpty, !value.weekdays.isEmpty else { return }
        value.updatedAt = Date()
        if let index = routine.reminders.firstIndex(where: { $0.id == value.id }) { routine.reminders[index] = value }
        else { routine.reminders.append(value) }
        saveRoutine()
    }

    func deleteReminder(_ id: UUID) { routine.remove(id); saveRoutine(); refreshActivity() }
    func toggleReminder(_ reminder: RoutineReminder) {
        var value = reminder; value.enabled.toggle(); upsert(value)
    }

    func preview(_ kind: ReminderKind) {
        dashboard = false
        act(kind.activity, text: kind.title + " ♡", seconds: 12)
    }

    func finishReminder(celebrate: Bool = true) {
        guard !routine.pending.isEmpty else { return }
        routine.pending.removeFirst()
        saveRoutine()
        refreshActivity()
        if currentReminder == nil && celebrate { act("celebrate", text: "A little care goes a long way. ♡") }
    }

    func snoozeReminder() {
        routine.snoozeFirst(now: Date())
        saveRoutine()
        refreshActivity()
        if currentReminder == nil { act("idle", text: "Of course. I'll be here in ten minutes.") }
    }

    private func refreshActivity() {
        if let reminder = currentReminder { activity = reminder.kind.activity; message = reminder.title }
        else { activity = focusEnd == nil ? "idle" : "focus"; message = nil }
        actionEnds = nil
    }

    func scheduleWater(minutes: Double) {
        waterDue = Date().addingTimeInterval(minutes * 60)
        UserDefaults.standard.set(waterDue, forKey: "waterDue")
        act("wave", text: "I'll remind you. Take your time. ♡")
    }

    func startFocus() {
        pausedRemaining = nil
        UserDefaults.standard.removeObject(forKey: "pausedFocus")
        remaining = 25 * 60
        focusEnd = Date().addingTimeInterval(25 * 60)
        UserDefaults.standard.set(focusEnd, forKey: "focusEnd")
        act("focus", text: "Let's make a little progress together.")
    }

    func stopFocus() {
        focusEnd = nil
        pausedRemaining = nil
        remaining = 0
        UserDefaults.standard.removeObject(forKey: "pausedFocus")
        UserDefaults.standard.removeObject(forKey: "focusEnd")
        act("idle", text: "A pause is lovely, too.")
    }

    func pauseFocus() {
        guard let end = focusEnd else { return }
        let seconds = max(0, Int(ceil(end.timeIntervalSinceNow)))
        guard seconds > 0 else { tick(); return }
        remaining = seconds
        pausedRemaining = seconds
        focusEnd = nil
        UserDefaults.standard.set(seconds, forKey: "pausedFocus")
        UserDefaults.standard.removeObject(forKey: "focusEnd")
        act("idle", text: "Take a breath. I'll keep your place.")
    }

    func resumeFocus() {
        guard let seconds = pausedRemaining else { return }
        focusEnd = Date().addingTimeInterval(Double(seconds))
        pausedRemaining = nil
        UserDefaults.standard.removeObject(forKey: "pausedFocus")
        UserDefaults.standard.set(focusEnd, forKey: "focusEnd")
        act("focus", text: "Ready when you are. ♡")
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let model = CompanionModel()
    let character = CharacterLibrary()
    var panel: NSPanel!
    var status: NSStatusItem!
    var routineWindow: NSWindow?
    var studioWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        model.openRoutine = { [weak self] in self?.showRoutine() }
        model.openStudio = { [weak self] in self?.showStudio() }
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 340, height: 560),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.title = "TinyMe Companion"
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.delegate = self
        panel.contentView = NSHostingView(rootView: CompanionView(model: model, library: character))
        if let raw = UserDefaults.standard.string(forKey: "position") {
            panel.setFrameOrigin(NSPointFromString(raw))
        } else if let screen = NSScreen.main {
            panel.setFrameOrigin(NSPoint(x: screen.visibleFrame.maxX - 370, y: screen.visibleFrame.minY + 12))
        }
        clampPosition()
        panel.orderFrontRegardless()
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        status.button?.title = "♡"
        status.button?.toolTip = "TinyMe — a little company"
        let menu = NSMenu()
        menu.addItem(withTitle: "Show TinyMe", action: #selector(show), keyEquivalent: "")
        menu.addItem(withTitle: "Open Dashboard", action: #selector(openDashboard), keyEquivalent: "")
        menu.addItem(withTitle: "My Daily Routine…", action: #selector(showRoutine), keyEquivalent: ",")
        menu.addItem(withTitle: "Character Studio…", action: #selector(showStudio), keyEquivalent: "")
        menu.addItem(withTitle: "Hide TinyMe", action: #selector(hide), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit TinyMe", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        status.menu = menu
        let mainMenu = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu(title: "TinyMe")
        for (title, action, key) in [("My Daily Routine…", #selector(showRoutine), ","), ("Character Studio…", #selector(showStudio), ""), ("Quit TinyMe", #selector(quit), "q")] {
            let item = appMenu.addItem(withTitle: title, action: action, keyEquivalent: key)
            item.target = self
        }
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)
        // Standard edit actions make keyboard shortcuts work in reminder text fields.
        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        for (title, selector, key) in [("Undo", "undo:", "z"), ("Cut", "cut:", "x"), ("Copy", "copy:", "c"), ("Paste", "paste:", "v"), ("Select All", "selectAll:", "a")] {
            editMenu.addItem(withTitle: title, action: Selector(selector), keyEquivalent: key)
        }
        editItem.submenu = editMenu; mainMenu.addItem(editItem); NSApp.mainMenu = mainMenu
        NotificationCenter.default.addObserver(self, selector: #selector(screenChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    @objc func show() { clampPosition(); panel.orderFrontRegardless() }
    @objc func openDashboard() { model.dashboard = true; show() }
    @objc func hide() { panel.orderOut(nil) }
    @objc func quit() { NSApp.terminate(nil) }
    @objc func screenChanged() { clampPosition() }
    @objc func showRoutine() {
        if routineWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 650),
                                  styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            window.title = "TinyMe — My Daily Routine"
            window.minSize = NSSize(width: 650, height: 520)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: RoutineView(model: model))
            window.center()
            routineWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        routineWindow?.makeKeyAndOrderFront(nil)
    }

    @objc func showStudio() {
        if studioWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 690, height: 650),
                                  styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
            window.title = "TinyMe — Character Studio"
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: CharacterStudio(library: character))
            window.center(); studioWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        studioWindow?.makeKeyAndOrderFront(nil)
    }

    func windowDidMove(_ notification: Notification) {
        UserDefaults.standard.set(NSStringFromPoint(panel.frame.origin), forKey: "position")
    }

    func clampPosition() {
        guard let screen = NSScreen.screens.max(by: { a, b in
            let ar = a.visibleFrame.intersection(panel.frame)
            let br = b.visibleFrame.intersection(panel.frame)
            return max(0, ar.width) * max(0, ar.height) < max(0, br.width) * max(0, br.height)
        }) else { return }
        let area = screen.visibleFrame
        panel.setFrameOrigin(NSPoint(
            x: max(area.minX, min(panel.frame.minX, area.maxX - panel.frame.width)),
            y: max(area.minY, min(panel.frame.minY, area.maxY - panel.frame.height))))
    }
}

// Only the visible character pad starts a window drag; dashboard buttons remain clickable.
struct DragPad: NSViewRepresentable {
    var clicked: () -> Void
    func makeNSView(context: Context) -> Pad { let view = Pad(); view.clicked = clicked; return view }
    func updateNSView(_ view: Pad, context: Context) { view.clicked = clicked }

    final class Pad: NSView {
        var clicked: (() -> Void)?
        var down: NSPoint?
        override func mouseDown(with event: NSEvent) { down = event.locationInWindow }
        override func mouseDragged(with event: NSEvent) {
            guard let start = down else { return }
            if hypot(event.locationInWindow.x - start.x, event.locationInWindow.y - start.y) > 4 {
                down = nil
                window?.performDrag(with: event)
            }
        }
        override func mouseUp(with event: NSEvent) {
            if down != nil { clicked?() }
            down = nil
        }
        override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
    }
}
