# TinyMe

A little you, living on your desktop. A native macOS companion built with SwiftUI and AppKit, with built-in pixel pets, personalized animation packs, and optional OpenAI or on-device image generation. The basic app and OpenAI integration have no third-party runtime dependencies; local generation installs an isolated Python/MLX environment.

## Meet your companion

A new Mac user starts with Apricot, the pixel kitten. Open the menu bar heart and select **My companions**. Click **Say hi**, **Giggle**, **Stroll**, **Focus** or **Sleep** to try the animations in a garden with drifting petals and moonlit fireflies. The **Up next** card shows the next scheduled reminder, snooze or water timer.

- Click the desktop companion for a cheerful hop and wave. Move the pointer over your companion for a second to bring out giggles and drifting hearts. They stop when the pointer rests or leaves. Right-click for quick actions. Drag and release for a gentle landing or, after a higher drop, a brief teary reaction.
- **Discover** lets you meet Apricot the cat, Pippin the dog, Clover the bunny and Juniper the fox. Save favorites, preview twelve moments and bring a pet home. Your personal character stays saved when you select a pet.
- **Studio** supports a photo, an existing character, a cat or a dog. Try five style samples and review a draft before applying it. A full pack has 18 actions. Older packs can use the expressive middle of a happy animation for giggling.
- **Reminders** lets you choose the time, repeat days and animation. A live preview shows the pose before you save. **Options** controls chimes and snooze length. **Waiting for you** keeps missed moments available for review.
- **Together** invites a pet to walk and play with your character. Toss a star ball for fetch or try a high-five. Single-companion mode is the default.
- **Focus** starts a 25-minute session you can pause and resume. Timers and your routine persist across launches.

## Settings

Open **Settings** from the menu bar heart, the right-click menu or Command-comma. Choose Appearance, Movement, Reactions, Sounds, Together, Quiet time or Desktop in the sidebar. **Sounds** offers Mochi, Dewdrop and Music box, plus separate controls for effects and greetings. People say “Hi!” in a cartoon voice. Choose **Bouncy Hi!** or **Soft Hi!** under **Character greeting**, or keep a wordless tune. The giggles, surprised pickup and little sobs match the selected cartoon voice. All sounds play offline. The [four pet calls](docs/audio-credits.md) stay the same when you change your character’s greeting. See the [settings guide](docs/settings.md) for all controls, including quiet hours and Reduce Motion.

## Requirements

macOS 13 or newer and Xcode with Swift 5.9 or newer. Finish installing Xcode, launch it, accept Apple's license yourself, and install its requested components. If your terminal still selects Command Line Tools, use `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` before a build command, or select Xcode in Xcode Settings → Locations → Command Line Tools.

## Run in Xcode

Open `Package.swift` with Xcode. Choose the TinyMe executable and My Mac, then Run. Look for the heart in the menu bar. Click the character for a wave or right-click for controls.

## Build a local app

Run `bash scripts/build-app.sh` in this folder. Open `build/TinyMe.app` in Finder. The script also creates a verified local archive at `build/TinyMe-macOS.zip`. The build checks the app and ZIP against a list of reviewed public files. Photos, Studio drafts, personal packs, private clips and preferences stay outside both. The 14 bundled audio clips include four pet calls, two cartoon greetings and eight character reactions. The Mac renders the remaining effects locally. These builds use an ad hoc signature for local development. Public distribution still needs signing and notarization.

## Current limits

This is an early prototype. The character, quick menu, routine editor, reminder save, reading preview, water preview, focus controls, full sprite-pack import, seated work preview, and cozy bed preview have been checked in the running app. Physical sleep/wake and monitor changes still need manual verification. Reminders animate only while the app is running and the Mac is awake; this is not a wake-up alarm that wakes a sleeping Mac. Recurrences use the Mac's local time zone. Up to 24 hours of missed scheduled reminders are queued after wake/relaunch; older missed events are skipped. A spring DST gap moves that day's reminder to the next valid time, and a repeated fall time delivers once. Local generation is experimental: exact likeness, style fidelity and aligned sprite sheets require visual review. No system notifications, calendar access, automatic meeting detection, or window climbing yet. The character has its own stable window, with separately positioned bubbles above, below or beside it. Popup visibility does not move the character. The character window ignores mouse events outside its interaction rectangle; idle speech is click-through. Those rectangles do not trace every transparent pixel.

## Personalize the character

Open Character Studio from the TinyMe menu or Studio in the home sidebar. Choose My photo, Little cat or Little dog, then select Pocket Pixels, Paper Pop, Cloud Plush, Mini Muse or Clay Charm. Pixel art is the default. A built-in pixel cat/dog works immediately without generator setup. OpenAI creation uses a user-owned key stored in Keychain and explicit confirmation before paid requests. GPT Image 2.6 Sunburst is the default cloud model. The current desktop character or uploaded photo can be used as the likeness reference. Local generation remains available and requires Apple Silicon, macOS 14+, an isolated engine installation and a large first-run model download. Review the draft before applying it, then optionally create and review the 18-action pack. A 3D toy style produces rendered images, not a rigged 3D model.

Photos and creations live under `~/Library/Application Support/TinyMe`, outside the public repository. Local creation uses the photo on this Mac. OpenAI creation sends the selected reference and prompt to OpenAI only after confirmation. Manual transparent PNG and animation-folder imports are also supported. See [OpenAI setup](docs/openai-generation.md) and [the studio guide](docs/character-studio.md) for simple instructions, storage details and quality limits, and [character-packs.md](docs/character-packs.md) for the animation format.

## Set up your routine

Choose Reminders from the sidebar or the heart menu. Add a reminder, write its title, choose an animation and time, select repeat days, and save. Preview plays the pose on the desktop without scheduling a reminder. Your active reminders appear first; paused reminders and ideas appear below them. A newly saved reminder starts at its next matching time. Click Done, Snooze, or Dismiss in a due reminder's bubble. The most recent item from the last hour takes priority on the desktop. Older items stay in Waiting for you until you handle them. Preview leaves a real due reminder undisturbed.

Personal schedules live in macOS UserDefaults, not in this repository. Optional local JSON imports are supported at launch using `--import-routine /absolute/path/to/file.json`; the file must contain an array encoded as `RoutineReminder` values. Imports merge by ID, validate times/days, and take effect on a fresh app launch. Keep personal import files under the ignored `.local/` folder.

## Manual verification

1. Build and run. Check transparent background, compact quick menu, and built-in neighbor selection and personal-character restoration.
2. Click versus drag the character. Check Show, Hide, Quit from the menu bar.
3. Preview Water, snooze it, relaunch, and confirm its due time persists.
4. Start focus, pause, resume, and end. Also relaunch during active and paused sessions; confirm the original finish time or paused duration is restored.
5. Try quiet animations and macOS Reduce Motion.
6. Move between monitors; disconnect a monitor and confirm the character remains reachable.

## Automated checks

Run `swift test` and `swift scripts/check-studio-assets.swift`. To verify an existing build, run `python3 scripts/check-public-bundle.py build/TinyMe.app build/TinyMe-macOS.zip`. Review any new public art before adding its SHA-256 digest to `scripts/public-resources.sha256`. Checks cover greeting choreography, motion bounds, sound decoding and volume headroom, all bundled illustration and sprite grids, repeat weekdays, exactly-once delivery after persistence, snooze boundaries, newly edited and disabled schedules, bounded wake catch-up, daylight-saving gaps/repeats, deleting queued reminders, sprite atlas coordinates, invalid frame paths/grids, bounded wandering, settings migration, quiet hours across midnight, subject/style propagation to all actions, person accessories, animal prompts, recipe persistence, mocked OpenAI requests, reference edits, API errors, cancellation, no automatic paid retries, popup placement at screen edges and across negative monitor coordinates, gentle idle cadence, interaction/wake cooldowns, disabled behaviors, long and nearby roaming bounds, edge-aware destinations, high-drop trajectories, preference migration, click-only greetings, fetch completion, cancellation and bounded fast throws.

## Next milestones

Stay focused on Mac: refine desktop hit testing and animation choreography; add launch at login, optional system notifications and onboarding, then prepare a signed/notarized distribution build. Benchmark local generation across all subject/style combinations and improve animation consistency before calling it production-ready. Mobile is future scope; portable PNG/JSON packs and identity-independent action directions can be reused, but there is no mobile app yet.

## GitHub

Source and scripts belong in GitHub. Generated `.build` and `build` folders and per-user Xcode settings are ignored. Connect this folder to the intended repository before pushing. Never commit credentials or personal photos.
