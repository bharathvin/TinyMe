# TinyMe

A little you, living on your desktop. A native macOS companion built with SwiftUI and AppKit, with original animated vector artwork and no external dependencies.

## First prototype

- Transparent floating companion; drag the character to move, click to open its dashboard.
- Breathing, blinking, waving, water, focus, and celebration poses.
- Three sweater colors and quiet animations; respects the system Reduce Motion setting.
- Water reminders (30 minutes, with a preview and snooze).
- A 25-minute focus timer with pause/resume; active and paused sessions are saved for relaunch.
- Menu bar heart for Show, Open Dashboard, Hide, and Quit.
- Settings and due dates saved on your Mac using UserDefaults. No accounts or network services.

## Requirements

macOS 13 or newer and Xcode with Swift 5.9 or newer. Finish installing Xcode, launch it, accept Apple's license yourself, and install its requested components. If your terminal still selects Command Line Tools, use `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` before a build command, or select Xcode in Xcode Settings → Locations → Command Line Tools.

## Run in Xcode

Open `Package.swift` with Xcode. Choose the TinyMe executable and My Mac, then Run. The app uses a menu bar heart rather than a Dock icon. Click the character for controls.

## Build a local app

Run `bash scripts/build-app.sh` in this folder. Open `build/TinyMe.app` in Finder. This is a locally ad-hoc signed development app, not a notarized public release.

## Current limits

This is an early prototype. The desktop character, dashboard layout, water preview, and focus start/pause/resume/end controls have been checked in the running app. Sleep/wake and monitor changes still need manual verification. Reminders animate only while the app is running and the Mac is awake. An overdue reminder is presented once on the next tick after wake/relaunch. No system notifications, photo avatars, calendar access, automatic meeting detection, or window climbing yet. Goodbye is a manual preview. The floating panel has a rectangular mouse region; transparent areas may intercept clicks.

## Manual verification

1. Build and run. Check transparent background, readable dashboard, and sweater changes.
2. Click versus drag the character. Check Show, Hide, Quit from the menu bar.
3. Preview Water, snooze it, relaunch, and confirm its due time persists.
4. Start focus, pause, resume, and end. Also relaunch during active and paused sessions; confirm the original finish time or paused duration is restored.
5. Try quiet animations and macOS Reduce Motion.
6. Move between monitors; disconnect a monitor and confirm the character remains reachable.

## Next milestones

Refine animation and desktop hit testing; add editable reminders, accessible keyboard controls, onboarding and character customization, then prepare a signed/notarized distribution build.

## GitHub

Source and scripts belong in GitHub. Generated `.build` and `build` folders and per-user Xcode settings are ignored. Connect this folder to the intended repository before pushing. Never commit credentials or personal photos.
