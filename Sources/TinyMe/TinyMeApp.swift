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
    @Published var pointerDown = false
    @Published var bubbleHovered = false
    @Published var bubbleSide: BubblePlacement.Side = .above
    private var quickMenuUntil: Date?
    @Published var message: String?
    @Published var activity = "idle"
    @Published var focusEnd: Date?
    @Published var remaining = 0
    @Published var pausedRemaining: Int?
    var hasFocus: Bool { focusEnd != nil || pausedRemaining != nil }
    @Published var waterDue: Date?
    @Published var routine: RoutineState
    var openRoutine: (() -> Void)?
    var openHome: (() -> Void)?
    var openStudio: (() -> Void)?
    var openNeighbors: (() -> Void)?
    var openSettings: (() -> Void)?
    var chooseSound: (() -> Void)?
    var resetPlacement: (() -> Void)?
    var previewWalk: (() -> Void)?
    var previewLift: (() -> Void)?
    var tossBall: (() -> Void)?
    var sharedHighFive: (() -> Void)?
    @Published var friendshipPlaying = false
    @Published var highFive: HighFive?
    var pointerOverBall = false
    var stopVoices: (() -> Void)?
    @Published var friendshipStatus = "Enable together time to invite a pet."
    var visibilityChanged: (() -> Void)?
    var preferencesChanged: (() -> Void)?
    @Published var homeSection: HomeSection = .companions
    @Published var controlsOpen = false
    @Published var companionVisible = true
    @Published var settingsError: String?
    @Published var quietUntil: Date? {
        didSet { UserDefaults.standard.set(quietUntil, forKey: "quietUntil") }
    }
    @Published var preferences: CompanionPreferences {
        didSet {
            if let data = try? JSONEncoder().encode(preferences) { UserDefaults.standard.set(data, forKey: "preferences.v1") }
            preferencesChanged?()
        }
    }
    var dragStarted: (() -> Void)?
    var dragFinished: (() -> Void)?
    var interactionSound: ((CompanionSound, ReactionSource) -> Void)?
    func playReaction(_ cue: CompanionSound, source: ReactionSource = .companion) {
        interactionSound?(cue, source)
    }
    var previewSound: ((CompanionSound, SoundStyle) -> Void)?
    var hoverSound: ((Bool, ReactionSource) -> Void)?
    @Published var isFalling = false
    @Published var interactionText: String?
    var speakGreeting: ((GreetingTrigger) -> Void)?
    @Published var reactionActivity: String?
    var reactionStarted = Date()
    @Published var walkPlan: WanderPlan?
    var locomotionActivity: String? { walkPlan.map { $0.targetX > $0.startX ? "walk-right" : "walk-left" } }
    @Published var isDragging = false
    @Published var hoverHappy = false
    @Published var patActive = false
    var hoverStarted = Date()
    var laughStarted = Date.distantPast
    var wandering: Bool { get { preferences.wandering } set { preferences.wandering = newValue } }
    var greetingSound: Bool { get { preferences.greetingSound } set { preferences.greetingSound = newValue } }
    var isQuiet: Bool { (quietUntil?.timeIntervalSinceNow ?? 0) > 0 || preferences.isQuiet(at: Date()) }
    var voiceAllowed: Bool { greetingSound && !isQuiet && !(preferences.muteDuringFocus && focusEnd != nil) }
    var displayActivity: String { isDragging || isFalling ? "dragged" : (reactionActivity ?? locomotionActivity ?? (hoverHappy && activity == "idle" ? "giggle" : activity)) }
    var canBePlayful: Bool { !pointerDown && !reduceMotion && !dashboard && !controlsOpen && !isQuiet && !isDragging && !isFalling && !friendshipPlaying && !hoverHappy && reactionActivity == nil && currentReminder == nil && focusEnd == nil && activity == "idle" }
    var canWander: Bool { wandering && canBePlayful }
    var visibleMessage: String? {
        if let reminder = currentReminder { return reminder.title }
        if let interactionText, preferences.idleBubbles { return interactionText }
        if isDragging { return preferences.idleBubbles && !preferences.pickup.isEmpty ? preferences.pickup : nil }
        return preferences.idleBubbles || activity != "idle" ? message : nil
    }
    var characterBottom: Double { 0 }
    var overlayHeight: Double {
        (preferences.showName ? 30 : 0) + 205 * preferences.characterScale + 16
    }
    var bubbleWidth: Double {
        guard !dashboard && currentReminder == nil else { return 320 }
        let width = ((visibleMessage ?? "") as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 13, weight: .semibold)]).width
        return min(280, max(110, ceil(width) + 76))
    }
    var bubbleHeight: Double {
        if dashboard { return 188 }
        if currentReminder == nil && (isDragging || interactionText != nil) { return 94 }
        let text = visibleMessage ?? ""
        let font = NSFont.systemFont(ofSize: currentReminder == nil ? 13 : 15, weight: .semibold)
        let textHeight = ceil((text as NSString).boundingRect(with: NSSize(width: max(60, bubbleWidth - 75), height: 2000),
            options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: [.font: font]).height)
        let controls: Double = currentReminder == nil ? 66 : 164 + (waitingCount > 1 ? 24 : 0)
        return max(80, textHeight + controls)
    }
    var hasBubble: Bool { dashboard || visibleMessage != nil }
    func beginFetch() {
        highFive = nil
        friendshipPlaying = true
        hoverHappy = false
        patActive = false
        stopVoices?()
        interactionText = nil
        react("curious", seconds: 1.4)
    }
    func waveHello() {
        guard !isDragging, !isFalling, !friendshipPlaying, !pointerOverBall else { return }
        dashboard = false
        if currentReminder == nil { message = nil; interactionText = nil }
        react("wave", seconds: GreetingMotion.duration)
        if Date().timeIntervalSince(lastHello) > 1.5 {
            lastHello = Date(); speakGreeting?(.click)
        }
    }
    func toggleQuickMenu() {
        guard currentReminder == nil else { return }
        dashboard.toggle(); quickMenuUntil = dashboard ? Date().addingTimeInterval(12) : nil
    }
    private var reactionEnds: Date?
    private var reactionTimer: Task<Void, Never>?
    private var lastHello = Date.distantPast
    private var lastSleepSound = Date.distantPast
    var currentReminder: ReminderMoment? { routine.onDesktop }
    var waitingCount: Int { routine.pending.filter(routine.isCurrent).count }
    var reduceMotion: Bool { get { preferences.reduceMotion } set { preferences.reduceMotion = newValue } }
    private var clock: AnyCancellable?
    private var actionEnds: Date?

    init() {
        if let data = UserDefaults.standard.data(forKey: "preferences.v1"),
           let saved = try? JSONDecoder().decode(CompanionPreferences.self, from: data) { preferences = saved }
        else {
            var initial = CompanionPreferences()
            initial.reduceMotion = UserDefaults.standard.bool(forKey: "reduceMotion")
            initial.wandering = UserDefaults.standard.object(forKey: "wandering") as? Bool ?? true
            initial.greetingSound = UserDefaults.standard.object(forKey: "greetingSound") as? Bool ?? initial.greetingSound
            preferences = initial
        }
        quietUntil = UserDefaults.standard.object(forKey: "quietUntil") as? Date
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
        if dashboard, !bubbleHovered, let until = quickMenuUntil, until <= now { dashboard = false; quickMenuUntil = nil }
        if let end = quietUntil, end <= now { quietUntil = nil }
        if !isDragging && !isFalling, let end = reactionEnds, end <= now { reactionActivity = nil; reactionEnds = nil; interactionText = nil }
        let previous = currentReminder
        if routine.needsEvaluation(at: now) || waterDue.map({ $0 <= now }) == true {
            routine.evaluate(now: now)
            if previous != nil && currentReminder == nil { refreshActivity() }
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
            routine.pending.append(ReminderMoment(title: "A little water break?", kind: .water, due: due))
            routine.pending.sort { $0.due < $1.due }
            saveRoutine()
        }
        if let current = currentReminder {
            if current.id != previous?.id {
                dashboard = false; reactionActivity = nil; reactionEnds = nil; interactionText = nil
                if preferences.reminderChime && companionVisible && current.kind != .sleep && now.timeIntervalSince(current.due) < 10 {
                    playReaction(.nudge)
                }
            }
            if activity != current.kind.activity { activity = current.kind.activity }
            if message != current.title { message = current.title }
            actionEnds = nil
        } else if let end = actionEnds, end <= now {
            actionEnds = nil
            activity = focusEnd == nil ? "idle" : "focus"
            message = nil
        }
    }

    func act(_ name: String, text: String, seconds: Double = 5) {
        guard currentReminder == nil else { return }
        if reactionActivity == nil { reactionStarted = Date() }
        activity = name
        message = text
        actionEnds = Date().addingTimeInterval(seconds)
    }

    func saveRoutine() {
        if let data = try? JSONEncoder().encode(routine) { UserDefaults.standard.set(data, forKey: "routine.v1") }
    }

    func react(_ name: String, seconds: Double = 2) {
        reactionStarted = Date()
        reactionActivity = name
        reactionEnds = reactionStarted.addingTimeInterval(seconds)
        reactionTimer?.cancel()
        let started = reactionStarted
        reactionTimer = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000)) }
            catch { return }
            guard let self, self.reactionStarted == started, self.reactionActivity == name,
                  !self.isDragging, !self.isFalling else { return }
            self.reactionActivity = nil; self.reactionEnds = nil; self.interactionText = nil
        }
    }
    func beginDragging() {
        dashboard = false; isDragging = true; isFalling = false
        interactionText = nil
        reactionStarted = Date(); reactionActivity = "dragged"; reactionEnds = nil
        dragStarted?(); playReaction(.pickup)
    }
    func endDragging() {
        isDragging = false
        dragFinished?()
    }
    func finishLanding(high: Bool) {
        isFalling = false
        guard currentReminder == nil else { reactionActivity = nil; interactionText = nil; return }
        guard preferences.dropReactions else {
            reactionActivity = nil; interactionText = nil; playReaction(.landing); return
        }
        react(high ? "teary" : "landing", seconds: high ? 3.2 : 1.2)
        interactionText = high ? "Hug, please?" : "Ta-da!"
        playReaction(high ? .teary : .landing)
    }
    func previewGiggle() {
        guard preferences.petting, currentReminder == nil, focusEnd == nil, !isDragging, !isFalling, !isQuiet, !dashboard else { return }
        react("giggle", seconds: 1.6)
        interactionText = nil
        playReaction(.giggle)
    }
    func sleepySound(preview: Bool = false) {
        guard preferences.sleepSounds, preferences.interactionSounds, !isQuiet,
              !(preferences.muteDuringFocus && focusEnd != nil),
              preview || Date().timeIntervalSince(lastSleepSound) >= 60 else { return }
        lastSleepSound = Date(); playReaction(.sleepy)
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
    func demoReminder() {
        dashboard = false
        guard currentReminder == nil else { return }
        routine.pending.append(ReminderMoment(title: "Drink water 💧", kind: .water, due: Date()))
        reactionActivity = nil; reactionEnds = nil
        saveRoutine(); tick()
    }

    func finishReminder(celebrate: Bool = true) {
        guard let currentReminder else { return }
        resolve(currentReminder.id, celebrate: celebrate)
    }

    func resolve(_ id: UUID, celebrate: Bool = false) {
        let active = id == currentReminder?.id
        routine.pending.removeAll { $0.id == id }
        saveRoutine()
        guard active else { return }
        refreshActivity()
        if currentReminder == nil && celebrate {
            act("celebrate", text: "Yay! ♡", seconds: 2.4)
            if preferences.reminderChime { playReaction(.reward) }
        }
    }

    func snoozeReminder() {
        guard let id = currentReminder?.id else { return }
        routine.snooze(id, now: Date(), minutes: Double(preferences.snoozeMinutes))
        saveRoutine()
        refreshActivity()
        if currentReminder == nil { act("idle", text: "Back in \(preferences.snoozeMinutes) min ♡", seconds: 2) }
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
    let interactionAudio = InteractionSounds()
    let hoverAudio = InteractionSounds()
    let friendHoverAudio = InteractionSounds()
    let greetingAudio = InteractionSounds()
    private var dragSession = UUID()
    private var dropPlan: DropPlan?
    private var dropTimer: AnyCancellable?
    var wanderer: DesktopWanderer?
    var friendshipController: FriendshipController?
    private var lastPositionSave = Date.distantPast
    private var presentationChanges: AnyCancellable?
    private var resizeScheduled = false
    var panel: NSPanel!
    var bubblePanel: NSPanel!
    var status: NSStatusItem!
    var routineWindow: NSWindow?
    var studioWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        model.openHome = { [weak self] in self?.showCompanions() }
        model.openRoutine = { [weak self] in self?.showRoutine() }
        model.openStudio = { [weak self] in self?.showStudio() }
        model.openNeighbors = { [weak self] in self?.showNeighbors() }
        model.openSettings = { [weak self] in self?.showSettings() }
        model.stopVoices = { [weak self] in
            self?.greetingAudio.stop()
            self?.interactionAudio.stop()
            self?.hoverAudio.stop()
            self?.friendHoverAudio.stop()
        }
        model.speakGreeting = { [weak self] trigger in
            guard let self, GreetingPolicy.allows(trigger, enabled: self.model.greetingSound, quiet: self.model.isQuiet,
                focusMuted: self.model.preferences.muteDuringFocus && self.model.focusEnd != nil) else { return }
            let prefs = self.model.preferences
            let pet = self.character.activePet
            let cue = prefs.greetingTune.cue(for: pet)
            self.model.stopVoices?()
            self.greetingAudio.play(cue, volume: prefs.volume, style: prefs.soundStyle,
                preview: trigger == .preview,
                customClip: prefs.greetingClip(for: pet), greeting: prefs.greetingTune)
        }
        model.interactionSound = { [weak self] cue, source in
            guard let self, self.model.preferences.interactionSounds, !self.model.isQuiet,
                  !(self.model.preferences.muteDuringFocus && self.model.focusEnd != nil) else { return }
            if cue == .pickup || cue == .teary || cue == .giggle { self.model.stopVoices?() }
            let prefs = self.model.preferences
            self.interactionAudio.play(cue, volume: prefs.volume, style: prefs.soundStyle,
                voice: source.voice(for: self.character.activePet, tune: prefs.greetingTune))
        }
        model.previewSound = { [weak self] sound, style in
            guard let self, !self.model.isQuiet, !(self.model.preferences.muteDuringFocus && self.model.focusEnd != nil) else { return }
            let audio = sound.isGreeting ? self.greetingAudio : self.interactionAudio
            self.model.stopVoices?()
            audio.play(sound, volume: self.model.preferences.volume, style: style, preview: true,
                voice: ReactionSource.companion.voice(for: self.character.activePet, tune: self.model.preferences.greetingTune))
        }
        model.hoverSound = { [weak self] playing, source in
            guard let self else { return }
            let audio = source == .pet ? self.friendHoverAudio : self.hoverAudio
            guard playing, self.model.preferences.hoverGiggles, self.model.preferences.interactionSounds, !self.model.isQuiet,
                  !(self.model.preferences.muteDuringFocus && self.model.focusEnd != nil) else {
                audio.stop(); return
            }
            let prefs = self.model.preferences
            audio.play(.giggle, volume: prefs.volume * 0.65, style: prefs.soundStyle,
                voice: source.voice(for: self.character.activePet, tune: prefs.greetingTune))
        }
        model.chooseSound = { [weak self] in
            guard let self else { return }
            do {
                guard let path = try GreetingVoice.chooseClip() else { return }
                if self.character.activePet == nil { self.model.preferences.customSoundPath = path }
                else { self.model.preferences.petSoundPath = path }
            } catch { self.model.settingsError = error.localizedDescription }
        }
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 340, height: model.overlayHeight),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.title = "TinyMe Companion"
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.acceptsMouseMovedEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.delegate = self
        panel.contentView = NSHostingView(rootView: CompanionView(model: model, library: character))
        let moments = LittleMomentPanel(contentRect: NSRect(x: 0, y: 0, width: model.bubbleWidth, height: model.bubbleHeight),
                              styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        moments.dismiss = { [weak model] in model?.dashboard = false }
        bubblePanel = moments
        bubblePanel.title = "TinyMe Little Moments"
        bubblePanel.isOpaque = false; bubblePanel.backgroundColor = .clear; bubblePanel.hasShadow = false
        bubblePanel.hidesOnDeactivate = false
        bubblePanel.contentView = NSHostingView(rootView: CompanionBubbleView(model: model))
        presentationChanges = model.objectWillChange.sink { [weak self] _ in
            guard let self, !self.resizeScheduled else { return }
            self.resizeScheduled = true
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.resizeScheduled = false
                self.resizeOverlay()
            }
        }
        model.preferencesChanged = { [weak self] in self?.applyPresentation() }
        model.visibilityChanged = { [weak self] in
            guard let self else { return }
            if self.model.companionVisible { self.show() } else { self.hide() }
        }
        model.resetPlacement = { [weak self] in self?.resetPosition() }
        applyPresentation()
        if let raw = UserDefaults.standard.string(forKey: "position") {
            panel.setFrameOrigin(NSPointFromString(raw))
        } else if let screen = NSScreen.main {
            panel.setFrameOrigin(NSPoint(x: screen.visibleFrame.maxX - 370, y: screen.visibleFrame.minY + 12))
        }
        clampPosition(); settleOnGround()
        panel.orderFrontRegardless()
        updateBubblePosition()
        wanderer = DesktopWanderer(model: model, panel: panel, canWalk: { [weak character] in
            guard let character else { return false }
            return !character.hasArtwork || (character.frames["walk-right"] != nil && character.frames["walk-left"] != nil)
        }, playfulActions: { [weak character] in
            guard let character else { return [] }
            if !character.hasArtwork { return ["curious", "happy"] }
            return ["curious", "happy", "stretch"].filter { character.frames[$0] != nil }
        })
        friendshipController = FriendshipController(model: model, owner: panel, library: character,
            stopWalking: { [weak self] in self?.wanderer?.rest(for: 20) })
        model.tossBall = { [weak self] in self?.friendshipController?.toss() }
        model.sharedHighFive = { [weak self] in self?.friendshipController?.highFive() }
        model.previewWalk = { [weak self] in
            guard let self else { return }
            self.model.dashboard = false
            self.wanderer?.previewStroll()
        }
        model.dragStarted = { [weak self] in
            guard let self else { return }
            self.dragSession = UUID()
            self.dropTimer = nil; self.dropPlan = nil
            self.wanderer?.rest(for: 20)
        }
        model.dragFinished = { [weak self] in self?.beginDrop() }
        model.previewLift = { [weak self] in
            guard let self, self.model.companionVisible, self.model.currentReminder == nil,
                  self.model.focusEnd == nil, !self.model.isDragging, !self.model.isFalling,
                  !self.model.reduceMotion, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
                  let screen = self.panel.screen ?? NSScreen.main else { return }
            self.model.beginDragging()
            let session = self.dragSession
            let y = min(self.panel.frame.minY + 250, screen.visibleFrame.maxY - self.panel.frame.height)
            self.panel.setFrameOrigin(NSPoint(x: self.panel.frame.minX, y: y))
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) { [weak self] in
                guard let self, self.dragSession == session, self.model.isDragging else { return }
                self.model.endDragging()
            }
        }
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        status.button?.title = "♡"
        status.button?.toolTip = "TinyMe — a little company"
        let menu = NSMenu()
        menu.addItem(withTitle: "Show TinyMe", action: #selector(show), keyEquivalent: "")
        menu.addItem(withTitle: "Quick actions", action: #selector(openDashboard), keyEquivalent: "")
        menu.addItem(withTitle: "My companions…", action: #selector(showCompanions), keyEquivalent: "")
        menu.addItem(withTitle: "Discover…", action: #selector(showNeighbors), keyEquivalent: "")
        menu.addItem(withTitle: "Reminders…", action: #selector(showRoutine), keyEquivalent: "")
        menu.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        menu.addItem(withTitle: "Character Studio…", action: #selector(showStudio), keyEquivalent: "")
        menu.addItem(withTitle: "Hide TinyMe", action: #selector(hide), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit TinyMe", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        status.menu = menu
        let mainMenu = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu(title: "TinyMe")
        for (title, action, key) in [("My companions…", #selector(showCompanions), "1"), ("Discover…", #selector(showNeighbors), ""), ("Reminders…", #selector(showRoutine), ""), ("Settings…", #selector(showSettings), ","), ("Character Studio…", #selector(showStudio), ""), ("Quit TinyMe", #selector(quit), "q")] {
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

    @objc func show() { model.companionVisible = true; clampPosition(); if !model.isDragging && !model.isFalling { settleOnGround() }; panel.orderFrontRegardless(); updateBubblePosition() }
    @objc func openDashboard() { model.dashboard = true; show() }
    @objc func hide() { model.companionVisible = false; bubblePanel.orderOut(nil); panel.orderOut(nil) }
    @objc func quit() { NSApp.terminate(nil) }
    @objc func screenChanged() {
        dropTimer = nil; dropPlan = nil; model.isFalling = false
        clampPosition(); if !model.isDragging { settleOnGround() }
        wanderer?.rest(for: 30, reanchor: true); updateBubblePosition()
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showCompanions()
        return true
    }
    @objc func showCompanions() { showHome(.companions) }
    @objc func showNeighbors() { showHome(.neighbors) }
    @objc func showRoutine() { showHome(.reminders) }
    @objc func showSettings() { showHome(.settings) }
    private func showHome(_ section: HomeSection) {
        model.homeSection = section
        model.dashboard = false
        if routineWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1000, height: 720),
                                  styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            window.title = "TinyMe — Your little day"
            window.minSize = NSSize(width: 900, height: 580)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: CompanionHome(model: model, library: character))
            window.delegate = self
            window.center()
            routineWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        routineWindow?.makeKeyAndOrderFront(nil)
        model.controlsOpen = true
    }

    @objc func showStudio() {
        if studioWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1100, height: 790),
                                  styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            window.minSize = NSSize(width: 1010, height: 700)
            window.title = "TinyMe — Character Studio"
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: CharacterStudio(library: character, model: model))
            window.delegate = self
            window.center(); studioWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        studioWindow?.makeKeyAndOrderFront(nil)
        model.controlsOpen = true
    }

    private func applyPresentation() {
        guard panel != nil else { return }
        panel.level = model.preferences.keepAbove ? .floating : .normal
        panel.collectionBehavior = model.preferences.allDesktops ? [.canJoinAllSpaces, .fullScreenAuxiliary] : []
        bubblePanel?.level = panel.level
        bubblePanel?.collectionBehavior = panel.collectionBehavior
        wanderer?.rest(for: 3)
    }
    private func resizeOverlay() {
        guard panel != nil else { return }
        if !model.voiceAllowed || model.preferences.volume == 0 {
            greetingAudio.stop()
        }
        if !model.preferences.hoverGiggles { hoverAudio.stop(); friendHoverAudio.stop() }
        if !model.preferences.interactionSounds || model.preferences.volume == 0 || model.isQuiet || (model.preferences.muteDuringFocus && model.focusEnd != nil) {
            interactionAudio.stop()
            hoverAudio.stop()
            friendHoverAudio.stop()
        }
        // Only appearance settings resize the character window. Opening a bubble cannot change its origin.
        if abs(panel.frame.height - model.overlayHeight) > 0.5 {
            var frame = panel.frame; frame.size.height = model.overlayHeight
            panel.setFrame(frame, display: true); clampPosition()
            if !model.isDragging && !model.isFalling { settleOnGround() }
        }
        updateBubblePosition()
    }
    private func updateBubblePosition() {
        guard panel != nil, bubblePanel != nil else { return }
        guard model.hasBubble, model.companionVisible, panel.isVisible else { bubblePanel.orderOut(nil); return }
        guard let screen = panel.screen ?? NSScreen.main else { return }
        let width = 210 * model.preferences.characterScale
        let character = CGRect(x: panel.frame.midX - width / 2, y: panel.frame.minY + model.characterBottom,
                               width: width, height: 205 * model.preferences.characterScale)
        let placement = BubblePlacement.resolve(character: character, bubble: CGSize(width: model.bubbleWidth, height: model.bubbleHeight), screen: screen.visibleFrame)
        if model.bubbleSide != placement.side { model.bubbleSide = placement.side }
        bubblePanel.setFrame(placement.frame, display: true)
        bubblePanel.ignoresMouseEvents = !(model.dashboard || model.currentReminder != nil)
        if !bubblePanel.isVisible { bubblePanel.orderFrontRegardless() }
        // An explicitly clicked menu can take keyboard focus; scheduled reminders never interrupt typing.
        if model.dashboard && !bubblePanel.isKeyWindow { bubblePanel.makeKeyAndOrderFront(nil) }
    }
    private func beginDrop() {
        clampPosition()
        let now = Date()
        let area = (panel.screen ?? NSScreen.main)?.visibleFrame ?? panel.frame
        let ground = DropPlan.groundY(visibleMinY: area.minY, scale: model.preferences.characterScale)
        let plan = DropPlan(releaseY: panel.frame.minY, groundY: ground, screenHeight: area.height, started: now)
        let motion = model.preferences.dropReactions && !model.reduceMotion && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        guard motion, plan.duration > 0 else { settleOnGround(); completeDrop(high: motion && plan.isHigh); return }
        dropPlan = plan; model.isFalling = true; model.reactionActivity = "dragged"
        dropTimer = Timer.publish(every: 1.0 / 60, on: .main, in: .common).autoconnect().sink { [weak self] _ in
            guard let self, let plan = self.dropPlan else { return }
            let now = Date()
            if self.model.reduceMotion || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion || !self.model.companionVisible {
                self.settleOnGround(); self.completeDrop(high: false); return
            }
            self.panel.setFrameOrigin(NSPoint(x: self.panel.frame.minX, y: plan.position(at: now)))
            if plan.isFinished(at: now) { self.completeDrop(high: plan.isHigh) }
        }
    }
    private func completeDrop(high: Bool) {
        dropTimer = nil; dropPlan = nil
        clampPosition(); settleOnGround(); model.finishLanding(high: high)
        wanderer?.rest(for: high ? 30 : 20, reanchor: true)
        UserDefaults.standard.set(NSStringFromPoint(panel.frame.origin), forKey: "position")
    }
    private func settleOnGround() {
        guard let screen = panel.screen ?? NSScreen.main else { return }
        let y = DropPlan.groundY(visibleMinY: screen.visibleFrame.minY, scale: model.preferences.characterScale)
        panel.setFrameOrigin(NSPoint(x: panel.frame.minX, y: y))
    }
    private func resetPosition() {
        dropTimer = nil; dropPlan = nil; model.isFalling = false
        guard let screen = panel.screen ?? NSScreen.main else { return }
        panel.setFrameOrigin(NSPoint(x: screen.visibleFrame.maxX - panel.frame.width - 20, y: screen.visibleFrame.minY + 12))
        clampPosition(); settleOnGround()
        wanderer?.rest(for: 20, reanchor: true)
        UserDefaults.standard.set(NSStringFromPoint(panel.frame.origin), forKey: "position")
    }
    func windowWillClose(_ notification: Notification) {
        guard let closing = notification.object as? NSWindow else { return }
        model.controlsOpen = [routineWindow, studioWindow].compactMap { $0 }.contains {
            $0 !== closing && $0.isVisible && !$0.isMiniaturized
        }
    }
    func windowDidMiniaturize(_ notification: Notification) { updateControlsOpen() }
    func windowDidDeminiaturize(_ notification: Notification) { updateControlsOpen() }
    private func updateControlsOpen() {
        model.controlsOpen = [routineWindow, studioWindow].compactMap { $0 }.contains { $0.isVisible && !$0.isMiniaturized }
    }

    func windowDidMove(_ notification: Notification) {
        guard (notification.object as? NSWindow) === panel else { return }
        updateBubblePosition()
        guard Date().timeIntervalSince(lastPositionSave) >= 1 else { return }
        lastPositionSave = Date()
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
            y: max(DropPlan.groundY(visibleMinY: area.minY, scale: model.preferences.characterScale), min(panel.frame.minY, area.maxY - panel.frame.height))))
    }
}

final class LittleMomentPanel: NSPanel {
    var dismiss: (() -> Void)?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    override func cancelOperation(_ sender: Any?) { dismiss?() }
}

// Only the visible character pad starts a window drag; quick action buttons remain clickable.
struct DragPad: NSViewRepresentable {
    var pressedChanged: (Bool) -> Void
    var clicked: () -> Void
    var dragBegan: () -> Void
    var dragEnded: () -> Void
    var secondaryClicked: () -> Void = {}
    func makeNSView(context: Context) -> Pad { let view = Pad(); updateNSView(view, context: context); return view }
    func updateNSView(_ view: Pad, context: Context) { view.pressedChanged = pressedChanged; view.clicked = clicked; view.dragBegan = dragBegan; view.dragEnded = dragEnded; view.secondaryClicked = secondaryClicked }

    final class Pad: NSView {
        var pressedChanged: ((Bool) -> Void)?
        var clicked: (() -> Void)?
        var dragBegan: (() -> Void)?
        var dragEnded: (() -> Void)?
        var secondaryClicked: (() -> Void)?
        override func rightMouseDown(with event: NSEvent) { secondaryClicked?() }
        var down: NSPoint?
        var windowStart: NSPoint?
        var dragging = false
        override func mouseDown(with event: NSEvent) {
            down = NSEvent.mouseLocation; windowStart = window?.frame.origin
            dragging = false; pressedChanged?(true)
        }
        override func mouseDragged(with event: NSEvent) {
            guard let start = down, let origin = windowStart else { return }
            let point = NSEvent.mouseLocation
            if !dragging && hypot(point.x - start.x, point.y - start.y) > 6 {
                dragging = true; dragBegan?()
            }
            if dragging { window?.setFrameOrigin(NSPoint(x: origin.x + point.x - start.x, y: origin.y + point.y - start.y)) }
        }
        override func mouseUp(with event: NSEvent) {
            if dragging { dragEnded?() } else if down != nil { clicked?() }
            down = nil; windowStart = nil; dragging = false; pressedChanged?(false)
        }
        override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
    }
}
