# TinyMe

A little you, living on your desktop. A native macOS companion built with SwiftUI and AppKit, with a built-in character and support for imported personalized pixel-art animation packs. No external runtime dependencies.

## Current version

- Transparent floating companion; drag the character to move, click to open its dashboard.
- Softer chibi character with eye highlights, blush, breathing, blinking, and spring transitions.
- Character Studio with local reference-photo storage, transparent PNG import, sprite-sheet animation import, pose previews, and 16-action completeness tracking.
- Shared action directions define 16 animations: idle, wave, water, meal, stretch, exercise, read, work, sleep, celebrate, happy, curious, dragged, landing, walk-right, and walk-left.
- Animated water, meal, stretch, exercise, reading, work, bedtime, waving, and personal reminder poses.
- Daily routine editor: add/edit/delete reminder titles, times, animation types, and repeat weekdays.
- Enable or pause individual reminders; disabled starter ideas are included.
- A reminder queue with Done, Dismiss, and Snooze 10 minutes. Unhandled and snoozed reminders survive relaunch.
- Gentle wandering with walking cycles; click for delight, pick up for surprise, and set down for a soft landing. Wandering pauses for reminders, controls, focus work, quiet time and Reduced Motion.
- Reminder speech bubbles with a tail, clear text, Done, Dismiss and configurable snooze. Optional greeting audio uses a system voice or an imported short sound.
- A two-section home window: Reminders and Settings, with locally saved appearance, movement, phrase, audio, quiet-hour and desktop preferences.
- Three sweater colors for the built-in character and quiet animations; respects the system Reduce Motion setting.
- Water reminders (30 minutes, with a preview and snooze).
- A 25-minute focus timer with pause/resume; active and paused sessions are saved for relaunch.
- Menu bar heart for Show, Open Dashboard, My Daily Routine, Character Studio, Hide, and Quit. Command-comma opens the routine editor.
- Settings and due dates saved on your Mac using UserDefaults. No accounts or network services.

## Settings

Open Settings from the heart menu, the dashboard, or Command-comma. The home sidebar keeps Reminders separate from Settings. Controls cover nickname, character size/opacity, accent, wandering/pace, Reduced Motion, custom greeting and pickup text, optional voice or short imported greeting audio, volume, focus muting, scheduled quiet hours, temporary quiet mode, snooze length, window level, Spaces, visibility and position recovery. Quiet modes silence audio and wandering; reminder bubbles remain available. Settings save automatically. See [settings.md](docs/settings.md).

## Requirements

macOS 13 or newer and Xcode with Swift 5.9 or newer. Finish installing Xcode, launch it, accept Apple's license yourself, and install its requested components. If your terminal still selects Command Line Tools, use `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` before a build command, or select Xcode in Xcode Settings → Locations → Command Line Tools.

## Run in Xcode

Open `Package.swift` with Xcode. Choose the TinyMe executable and My Mac, then Run. The app uses a menu bar heart rather than a Dock icon. Click the character for controls.

## Build a local app

Run `bash scripts/build-app.sh` in this folder. Open `build/TinyMe.app` in Finder. This is a locally ad-hoc signed development app, not a notarized public release.

## Current limits

This is an early prototype. The character, dashboard, routine editor, reminder save, reading preview, water preview, focus controls, full sprite-pack import, seated work preview, and cozy bed preview have been checked in the running app. Physical sleep/wake and monitor changes still need manual verification. Reminders animate only while the app is running and the Mac is awake; this is not a wake-up alarm that wakes a sleeping Mac. Recurrences use the Mac's local time zone. Up to 24 hours of missed scheduled reminders are queued after wake/relaunch; older missed events are skipped. A spring DST gap moves that day's reminder to the next valid time, and a repeated fall time delivers once. No automatic photo-to-character generation, system notifications, calendar access, automatic meeting detection, or window climbing yet. The overlay shrinks around its content and ignores mouse events outside the character/card rectangles. Those rectangles do not trace every transparent pixel.

## Personalize the character

Open Character Studio from the TinyMe menu or the dashboard. Choose a reference photo to save it locally. Image generation is a separate workflow, not automatically performed when selecting a photo. Import a transparent PNG for a single pose, or an animation folder for matching reminder actions. The pose picker previews all 16 actions; the readiness count shows how many the pack contains. Missing actions use idle. Use original companion switches back without deleting imported artwork. Reference photos can be removed separately.

Character Studio stores photos and artwork under `~/Library/Application Support/TinyMe/Character`, outside the source repository. The app does not upload them. The exportable character brief describes all 16 actions without including the photo. See [character-packs.md](docs/character-packs.md) for the file format and [local-generation.md](docs/local-generation.md) for the local-generation investigation.

## Set up your routine

Click TinyMe, then My daily routine, or choose Reminders from the heart menu. Add a reminder, write its title, choose an animation and time, select repeat days, and save. Preview plays the pose on the desktop without scheduling a reminder. Your active reminders appear first; paused reminders and ideas appear below them. A newly saved reminder starts at its next matching time. Click Done, Snooze, or Dismiss in a due reminder's bubble. If several are due, the next one appears after you handle the current one. Preview leaves a real due reminder undisturbed.

Personal schedules live in macOS UserDefaults, not in this repository. Optional local JSON imports are supported at launch using `--import-routine /absolute/path/to/file.json`; the file must contain an array encoded as `RoutineReminder` values. Imports merge by ID, validate times/days, and take effect on a fresh app launch. Keep personal import files under the ignored `.local/` folder.

## Manual verification

1. Build and run. Check transparent background, readable dashboard, and sweater changes.
2. Click versus drag the character. Check Show, Hide, Quit from the menu bar.
3. Preview Water, snooze it, relaunch, and confirm its due time persists.
4. Start focus, pause, resume, and end. Also relaunch during active and paused sessions; confirm the original finish time or paused duration is restored.
5. Try quiet animations and macOS Reduce Motion.
6. Move between monitors; disconnect a monitor and confirm the character remains reachable.

## Automated checks

Run `swift test`. Thirteen tests cover repeat weekdays, exactly-once delivery after persistence, snooze boundaries, newly edited and disabled schedules, bounded wake catch-up, daylight-saving gaps/repeats, deleting queued reminders, sprite atlas coordinates, invalid frame paths/grids, bounded wandering, settings migration and quiet hours across midnight.

## Next milestones

Stay focused on Mac: refine desktop hit testing and animation choreography; add launch at login, optional system notifications and onboarding, then prepare a signed/notarized distribution build. Local photo-guided generation needs a quality benchmark before integrating it. Mobile is future scope; portable PNG/JSON packs and identity-independent action directions can be reused, but there is no mobile app yet.

## GitHub

Source and scripts belong in GitHub. Generated `.build` and `build` folders and per-user Xcode settings are ignored. Connect this folder to the intended repository before pushing. Never commit credentials or personal photos.
