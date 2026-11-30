# TinyMe

A little you, living on your desktop. A native macOS companion built with SwiftUI and AppKit, with built-in pixel pets, personalized animation packs, and optional OpenAI or on-device image generation. The basic app and OpenAI integration have no third-party runtime dependencies; local generation installs an isolated Python/MLX environment.

## Current version

- Transparent floating companion; drag the character to move, click for compact quick actions. The character window stays anchored while menus and reminder bubbles open separately.
- An original pixel-art cat by default, with a pixel dog alternative; gentle idle loops and small reactions.
- Redesigned Character Studio: photo, cat or dog subjects; five styles (pixels, sticker, plush, 3D toy, clay); quality, outfit and variation controls; OpenAI/local provider selection, secure user-owned API keys in Keychain, draft review, foreground removal and optional 18-action generation. PNG and animation-pack imports remain available.
- Shared action directions define 18 animations: idle, wave, water, meal, stretch, exercise, read, work, sleep, celebrate, happy, giggle, curious, dragged, landing, teary, walk-right, and walk-left.
- Animated water, meal, stretch, exercise, reading, work, bedtime, waving, and personal reminder poses.
- Daily routine editor: add/edit/delete reminder titles, times, animation types, and repeat weekdays.
- Enable or pause individual reminders; disabled starter ideas are included.
- A reminder queue with Done, Dismiss, and Snooze 10 minutes. Unhandled and snoozed reminders survive relaunch.
- Long walks across the current display, optional nearby strolls, dedicated cat/dog walking cycles and long rests, pointer avoidance, and occasional silent curious glances, stretches, waves or happy wiggles from the available character pack. Click for an excited hand/paw wave, hover for one second for looping cuddly giggles and floating hearts, right-click for quick actions, pick up for surprise, and set down for a soft landing. Wandering pauses for reminders, controls, focus work, quiet time and Reduced Motion.
- Cozy sleeping beds for all four built-in pets, with gentle breathing, drifting zzz and optional one-shot sleepy sounds. Reaction bubbles use short phrases and size to fit.
- Original pickup chirps, soft landing bounces and brief tiny-tears reactions after higher drops. Every release returns the companion to the current display floor; pickup stays startled until release. Gentle pointer strokes earn a happy wiggle, floating hearts and a tiny giggle. Separate sound/landing switches and preview buttons work for people and pets.
- Optional Together time pairs your character with a cat or dog: throwable bouncing ball, fetching and carrying it home, following, shared high-fives and copycat stretches. Single-companion mode is the default; Settings alone enables the extra friend.
- Reminder speech bubbles with a tail, clear text, Done, Dismiss and configurable snooze. Optional greeting audio uses a system voice or an imported short sound and plays only on companion clicks or an explicit Settings preview.
- A simple home with Little Neighbors, Reminders and Settings. Settings uses five focused categories with pinned navigation, while Character Studio keeps creation options folded away until needed.
- Little Neighbors is an offline collection with Apricot the cat, Pippin the dog, Clover the bunny and Juniper the fox, plus your saved personal character. Search, favorites, live moment previews and one-click selection are included.
- Built-in companion selection and quiet animations; respects the system Reduce Motion setting.
- Water reminders (30 minutes, with a preview and snooze).
- A 25-minute focus timer with pause/resume; active and paused sessions are saved for relaunch.
- Menu bar heart for Show, Quick actions, Reminders, Character Studio, Hide, and Quit. Command-comma opens the routine editor.
- Settings and due dates saved on your Mac using UserDefaults. Choose local creation or paid OpenAI creation with your own API key; generated artwork is stored locally.

## Settings

Open Settings from the heart menu, the quick menu, or Command-comma. The sidebar keeps Little Neighbors, Reminders and Settings separate. Settings categories are Appearance, Behavior, Sounds, Together and More. Controls cover nickname, character size/opacity, accent, wandering/pace, Reduced Motion, custom greeting and pickup text, optional voice or short imported greeting audio, volume, focus muting, scheduled quiet hours, temporary quiet mode, snooze length, window level, Spaces, visibility and position recovery. Quiet modes silence audio and wandering; reminder bubbles remain available. Settings save automatically. See [settings.md](docs/settings.md).

## Requirements

macOS 13 or newer and Xcode with Swift 5.9 or newer. Finish installing Xcode, launch it, accept Apple's license yourself, and install its requested components. If your terminal still selects Command Line Tools, use `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` before a build command, or select Xcode in Xcode Settings → Locations → Command Line Tools.

## Run in Xcode

Open `Package.swift` with Xcode. Choose the TinyMe executable and My Mac, then Run. The app uses a menu bar heart rather than a Dock icon. Click the character for a wave; right-click for controls.

## Build a local app

Run `bash scripts/build-app.sh` in this folder. Open `build/TinyMe.app` in Finder. This is a locally ad-hoc signed development app, not a notarized public release.

## Current limits

This is an early prototype. The character, quick menu, routine editor, reminder save, reading preview, water preview, focus controls, full sprite-pack import, seated work preview, and cozy bed preview have been checked in the running app. Physical sleep/wake and monitor changes still need manual verification. Reminders animate only while the app is running and the Mac is awake; this is not a wake-up alarm that wakes a sleeping Mac. Recurrences use the Mac's local time zone. Up to 24 hours of missed scheduled reminders are queued after wake/relaunch; older missed events are skipped. A spring DST gap moves that day's reminder to the next valid time, and a repeated fall time delivers once. Local generation is experimental: exact likeness, style fidelity and aligned sprite sheets require visual review. No system notifications, calendar access, automatic meeting detection, or window climbing yet. The character has its own stable window, with separately positioned bubbles above, below or beside it. Popup visibility does not move the character. The character window ignores mouse events outside its interaction rectangle; idle speech is click-through. Those rectangles do not trace every transparent pixel.

## Personalize the character

Open Character Studio from the TinyMe menu or Create a character in the home sidebar. Choose My photo, Little cat or Little dog, then select Pocket Pixels, Paper Pop, Cloud Plush, Mini Muse or Clay Charm. Pixel art is the default. A built-in pixel cat/dog works immediately without generator setup. OpenAI creation uses a user-owned key stored in Keychain and explicit confirmation before paid requests. GPT Image 2.6 Sunburst is the default cloud model. The current desktop character or uploaded photo can be used as the likeness reference. Local generation remains available and requires Apple Silicon, macOS 14+, an isolated engine installation and a large first-run model download. Review the draft before applying it, then optionally create and review the 18-action pack. A 3D toy style produces rendered images, not a rigged 3D model.

Photos and creations live under `~/Library/Application Support/TinyMe`, outside the public repository. Local creation uses the photo on this Mac. OpenAI creation sends the selected reference and prompt to OpenAI only after confirmation. Manual transparent PNG and animation-folder imports are also supported. See [OpenAI setup](docs/openai-generation.md) and [the studio guide](docs/character-studio.md) for simple instructions, storage details and quality limits, and [character-packs.md](docs/character-packs.md) for the animation format.

## Set up your routine

Click TinyMe, then My daily routine, or choose Reminders from the heart menu. Add a reminder, write its title, choose an animation and time, select repeat days, and save. Preview plays the pose on the desktop without scheduling a reminder. Your active reminders appear first; paused reminders and ideas appear below them. A newly saved reminder starts at its next matching time. Click Done, Snooze, or Dismiss in a due reminder's bubble. If several are due, the next one appears after you handle the current one. Preview leaves a real due reminder undisturbed.

Personal schedules live in macOS UserDefaults, not in this repository. Optional local JSON imports are supported at launch using `--import-routine /absolute/path/to/file.json`; the file must contain an array encoded as `RoutineReminder` values. Imports merge by ID, validate times/days, and take effect on a fresh app launch. Keep personal import files under the ignored `.local/` folder.

## Manual verification

1. Build and run. Check transparent background, compact quick menu, and built-in neighbor selection and personal-character restoration.
2. Click versus drag the character. Check Show, Hide, Quit from the menu bar.
3. Preview Water, snooze it, relaunch, and confirm its due time persists.
4. Start focus, pause, resume, and end. Also relaunch during active and paused sessions; confirm the original finish time or paused duration is restored.
5. Try quiet animations and macOS Reduce Motion.
6. Move between monitors; disconnect a monitor and confirm the character remains reachable.

## Automated checks

Run `swift test`. Sixty-eight tests cover repeat weekdays, exactly-once delivery after persistence, snooze boundaries, newly edited and disabled schedules, bounded wake catch-up, daylight-saving gaps/repeats, deleting queued reminders, sprite atlas coordinates, invalid frame paths/grids, bounded wandering, settings migration, quiet hours across midnight, subject/style propagation to all actions, person accessories, animal prompts, recipe persistence, mocked OpenAI requests, reference edits, API errors, cancellation, no automatic paid retries, popup placement at screen edges and across negative monitor coordinates, gentle idle cadence, interaction/wake cooldowns, disabled behaviors, long and nearby roaming bounds, edge-aware destinations, high-drop trajectories, preference migration, click-only greetings, fetch completion, cancellation and bounded fast throws.

## Next milestones

Stay focused on Mac: refine desktop hit testing and animation choreography; add launch at login, optional system notifications and onboarding, then prepare a signed/notarized distribution build. Benchmark local generation across all subject/style combinations and improve animation consistency before calling it production-ready. Mobile is future scope; portable PNG/JSON packs and identity-independent action directions can be reused, but there is no mobile app yet.

## GitHub

Source and scripts belong in GitHub. Generated `.build` and `build` folders and per-user Xcode settings are ignored. Connect this folder to the intended repository before pushing. Never commit credentials or personal photos.
