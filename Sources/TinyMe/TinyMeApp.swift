import AppKit
import SwiftUI
import Combine

@main
enum TinyMeApp {
    @MainActor static func main() {
        let app = NSApplication.shared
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
        if let end = focusEnd {
            remaining = max(0, Int(ceil(end.timeIntervalSince(now))))
            if remaining == 0 {
                focusEnd = nil
                UserDefaults.standard.removeObject(forKey: "focusEnd")
                act("celebrate", text: "Lovely work. Time for a little stretch!", seconds: 12)
            } else if actionEnds == nil { activity = "focus" }
        }
        // A persisted due date is consumed once, including after sleep or relaunch.
        if let due = waterDue, due <= now {
            waterDue = nil
            UserDefaults.standard.removeObject(forKey: "waterDue")
            act("water", text: "A little water break? 💧", seconds: 20)
        }
        if let end = actionEnds, end <= now {
            actionEnds = nil
            activity = focusEnd == nil ? "idle" : "focus"
            message = nil
        }
    }

    func act(_ name: String, text: String, seconds: Double = 5) {
        activity = name
        message = text
        actionEnds = Date().addingTimeInterval(seconds)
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
    var panel: NSPanel!
    var status: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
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
        panel.contentView = NSHostingView(rootView: CompanionView(model: model))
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
        menu.addItem(withTitle: "Hide TinyMe", action: #selector(hide), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit TinyMe", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        status.menu = menu
        NotificationCenter.default.addObserver(self, selector: #selector(screenChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    @objc func show() { clampPosition(); panel.orderFrontRegardless() }
    @objc func openDashboard() { model.dashboard = true; show() }
    @objc func hide() { panel.orderOut(nil) }
    @objc func quit() { NSApp.terminate(nil) }
    @objc func screenChanged() { clampPosition() }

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
