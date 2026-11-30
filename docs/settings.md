# Make TinyMe yours

Open **Settings** from the menu bar heart, the compact character quick menu, or Command-comma. **Reminders** in the sidebar opens your schedule; **Settings** opens companion preferences. Character Studio stays available as a separate artwork tool.

## Included controls

- **Little look:** nickname, 65–140% character size, 40–100% opacity, and four accent colors.
- **Little habits:** gentle wandering, walking speed, and gentler movement. Roaming pauses while you use controls, during active focus work, while reminders are waiting, and during quiet time. Mac Reduce Motion is also respected.
- **Little words & sounds:** greeting/pickup bubble wording, idle chatter, optional greeting voice, volume, and imported audio. Leave a phrase blank for silence. Reminder text remains visible even when idle chatter is off.
- **Room to focus:** mute greetings during an active focus timer, scheduled quiet hours, and a temporary 30-minute quiet period. Quiet time pauses roaming and audio, not reminder delivery. Quiet hours can cross midnight; equal start/end times mean no quiet interval.
- **Gentle nudges:** choose 5, 10, 15 or 30 minutes for snooze, and try an actual water-reminder bubble.
- **A place on your desktop:** window level, all Spaces versus one desktop, nickname label, hide/show, corner recovery, and Character Studio.

Preferences save on the Mac. Existing reminder times and imported artwork are not reset when preferences change. Older preference records gain defaults for newly added fields.

## Greeting audio

Voice is off by default. Enable **Greeting on click** to hear a greeting only when clicking the companion, or press **Play** for an explicit preview. Startup, idle strolls and reminders never speak a greeting. Clicks have a short 1.5-second cooldown to avoid overlapping speech. Quiet time and Quiet focus also apply to previews. The default is the Mac's English voice saying “Hey!” with a soft volume and slightly raised pitch; it is not a copied voice recording from another app. Playback quality depends on the installed system voice.

**Choose sound…** imports an MP3, WAV, M4A, AIFF or CAF clip up to 3 MB and 10 seconds. Files are copied into TinyMe's Application Support folder. **Use the Mac's voice instead** switches back without deleting the original file. Preview is explicit and can play during quiet time; automatic sounds honor quiet time and focus muting.

## Useful next additions

Launch at login, a presentation-pause shortcut, per-reminder advance notice, and a compact missed-reminder summary would be useful follow-ups. They are not enabled or represented as working controls in this version. Automatic meeting/screen-sharing detection would need its own design and permission review.

## Verification

The running app was checked for separate sidebar sections, live size changes, theme changes, quiet-hours fields, a reminder showing the chosen 15-minute snooze, saved settings after relaunch, and a drag followed by its landing pose. Test values were restored afterward. Unit tests cover settings defaults/migration, out-of-range values, quiet intervals across midnight, and movement bounds. Audio quality, imported-file playback, physical sleep/wake and external-monitor behavior still need manual checks.

## Character clicks and quick actions

A character click shows a happy reaction and a compact menu with Reminders, Studio, Settings and a focus control. More actions include a water timer, a wave, ending focus and hiding TinyMe. Click the character again, press Escape or use the close button to dismiss. The menu closes after about 12 seconds when the pointer is away. Scheduled reminders take priority over this menu.

The character and popup use separate windows. A bubble appears above the character when there is room, below near the top edge, or beside it if vertical space is tight. Opening, closing or resizing a bubble cannot change the character window's origin. Wandering pauses immediately on mouse-down; actual dragging starts after six points of pointer movement measured in screen coordinates.

Validation: repeated clicks, Escape dismissal, the Settings shortcut, reminder rendering and dismissal of the temporary water test were exercised in the running app. The character's saved vertical position remained unchanged. Placement tests cover top/bottom/side fallbacks, horizontal edges and secondary displays with negative coordinates. Physical monitor reconnection and dragging between screens still need manual verification.

## Gentle roaming and little surprises

**Wander gently** defaults to **Long walks**: horizontal trips of 320–620 points across the current display, followed by 45–85 seconds of rest. Routes shorten when screen space is limited and turn toward available space at an edge. People, cats and dogs share the same movement rules. Built-in pixel pets have dedicated six-frame walking cycles. The first opportunity is after about 24 seconds of eligible idle time. **Little strolls** optionally keeps trips to 55–115 points within 200 points of where you place the character, with 50–100 seconds between starts. Dragging and position reset establish a new nearby patch. Walking speed remains configurable.

Use **Settings → Little habits → Show a walk**, or **Take a walk now** in the character menu, for an immediate demonstration. This explicit preview can run while Settings is open or the pointer is nearby; clicking/dragging, reminders, focus work, quiet time and Reduced Motion still stop it.

**Little surprises** is a separate switch, on by default. About every 2–3.5 minutes of eligible idle behavior, the character briefly uses an available curious, delighted, stretching or waving pose. Consecutive moments avoid repeating the same pose when alternatives exist. Only existing animation assets are used: no new image generation or paid API calls. Single-image characters without action frames stay still; built-in pixel pets use their available curious/happy motions.

A nearby pointer pauses autonomous behavior and gives at least 20 seconds of breathing room after the pointer leaves. Opening controls, interacting with the character, active focus, pending reminders, quiet hours, temporary quiet mode, Reduced Motion and hidden/locked sessions suppress autonomous behavior. Active focus blocks it even if another temporary pose is playing; a paused focus timer permits idle behavior. Wake and unlock have a 30-second cooldown, with no replay of missed actions. There is at least an 18-second quiet gap after walking and a 22-second gap after a playful moment.

Solo playful moments and strolls never speak a greeting. Reminders remain visible but do not say “hey.” Only clicking the companion or explicitly pressing the Settings sound preview can request the greeting; quiet and focus muting still apply.

Validation: 38 tests pass, including full-display/nearby bounds, edge-aware destinations and walk-length preference migration. The release app was built, signed and launched; Show a walk was exercised with the existing personal pack and the walking pose was observed. The saved origin moved from x=620 to x=1058 while y stayed at 105. All nine bundled style/pet assets pass structural alpha/grid checks; the new cat/dog walking sheets were also visually reviewed. Hardware sleep/lock, physical multi-display transitions and the longer-term subjective distraction level still need manual evaluation.

## Pickup, landings and tiny sounds

TinyMe uses original locally synthesized chirps for pickup, a soft landing and a brief descending teary squeak. No recordings from Furlo, microphone access, network requests or sound downloads are used. **Tiny sound effects** is separate from spoken greetings, defaults on, and uses **Volume** volume. Quiet time and Quiet focus suppress it; disabling sound or entering those modes also stops any current chirp. There is a short playback cooldown and only one interaction sound plays at a time.

**The desktop floor is home.** Launch, show, screen changes and every release settle the companion to the bottom of the current display’s usable desktop, just above the Dock. Name tags sit above the character. The origin compensates for sprite padding so feet sit near the floor. Clicks play an excited wave; right-click opens quick actions. Native mouse tracking updates position while held, keeps a startled dangling pose and starts gravity on mouse release. Every lift falls to the floor, including small lifts; it never stops at an old floating height or passes below the floor. Only an actual release more than 55% of the usable display height above the floor earns a brief teary reaction; otherwise a small squash, bounce and landing puffs settle it. A new drag cancels an in-progress fall. **Playful landings** defaults on; turning it off, using Reduced Motion, or hiding the character settles immediately. The same rules apply to people and pets.

Pickup adds a gentle startled sway and small surprise marks. Built-in pets have dedicated dangling pickup sprites; the original personal pack keeps its wide-eyed frames active until release. Tiny tears last about three seconds, with a small reassuring bubble, then the usual expression returns. Existing packs keep their artwork and use their pickup pose plus tear accents; new generation requests include a dedicated seventeenth teary action. Built-in pets have dedicated six-frame cry-and-recovery sheets. Reviewed personal packs can have the same dedicated action: sad brows, pout, sob, cheek wipe and relieved smile. Dedicated sheets play once, with no added tear overlay; older packs retain the fallback. Missing teary artwork does not prevent an older pack from working. Reminder text takes priority over reaction text.

Use **Lift & release**, **Soft landing**, **Tiny tears**, or **Try chirp** in Settings to preview these without changing position. Sound previews respect quiet settings. Landings and sounds can be disabled independently.

**Gentle pats** is on by default. The native Settings preview was exercised and its “Hehe… one more pat?” response observed; the preview holds for five seconds while actual pats stay brief. Move the pointer back and forth over the character without pressing: at least three reversals and 65 points of travel within 2.5 seconds trigger a happy pose, floating hearts, a little wiggle and an original synthesized giggle. Hovering, jitter and one-way passes do not count. Leaving the character, clicking, dragging, reminders, active focus, controls and quiet time reset progress; an eight-second cooldown prevents repeated giggles. Only the pointer location is sampled, using the existing local timer; no keyboard, application content or global event listener is needed. Reduced Motion keeps the smile and static hearts. Try **Settings → Little habits → Try a pat** to preview.

Validation: 48 tests cover full-display and short routes, floor-relative falling and completion, even small lifts, below-floor clamping, negative display coordinates, scaled sprite floor alignment, deliberate horizontal/vertical petting, hover/jitter/one-way rejection, exit resets, long-pause resets, cooldowns and preference migration. The signed release build is running. Lift & release was exercised onscreen: the pickup bubble was followed by the high-drop bubble, then the saved origin returned to the desktop floor (y=37 on the current display). The name tag was observed above the character. All 15 public artwork files and the private cry sheet pass alpha/grid checks; all new sheets were visually reviewed. The screen-control tool cannot reliably perform physical drags on the nonactivating panel, so native release behavior and real pointer rubbing still need a manual pass. Physical multi-display drag transitions and subjective listening still need manual evaluation.


## Together time and fetch

**Settings → Together → Together time → Invite a little friend** is off by default, including when upgrading from older preferences. It is the only place to enable the second companion. Choose a Little dog or Little cat. Enabling it activates a saved personal character if available, preserving the artwork; a personal character must be created/imported before the pair can appear. Turning it off removes both the extra pet and ball immediately and keeps the primary character. The onscreen demonstration was returned to single-companion mode afterward.

The smaller pet follows its person on the current display. **Little games together** controls the throwable ball and shared activities. Drag the orange ball and release: release velocity sets the throw, the ball bounces with gravity and friction, and the pet chases, picks it up, carries it back beside the person and celebrates together. Clicking without a throw still sends the pet to collect the dropped ball. **Toss a ball** offers an accessible alternative with the same fetch sequence. Fast throws bounce at the display boundaries and ceiling. A later toss replaces the prior game; hiding or disabling the pair discards the game.

**High-five together** brings the pet over before the person waves and the pet gives a happy paw wiggle. Occasional shared high-fives or curious copycat stretches happen after long rests when Little surprises is enabled. The pet can also be clicked/petted, picked up and released onto the floor. During focus work it rests quietly; a bedtime reminder gives it its sleepy pose. Quiet time, active reminders and focus cancel games and hide the ball. Reduced Motion disables throws and following; the extra pet remains a still companion. Disabling games keeps the friend and calm following. Show/hide, window level and Spaces follow the primary character.

Validation: 53 tests pass, including default solo migration and persistence, click-only greeting policy, complete fetch/return/celebration, cancellation and rethrows, fast edge/ceiling bounces and negative display coordinates. The release app was built and signed. Native UI testing enabled Together time through Settings, ran Toss a ball through “Ball delivered!”, observed the happy dog and hearts, ran the shared high-five, switched Together time off, and confirmed the normal clicked greeting menu. Manual ball dragging, physical multi-display behavior and subjective sound quality still need hands-on checks; the deterministic game and the button-driven full fetch both passed.


## Simpler home and Little Neighbors

The home sidebar has **Little Neighbors**, **Reminders**, **Settings**, and one **Create a character** entry point. Settings now has pinned **Appearance**, **Behavior**, **Sounds**, **Together** and **More** categories; changing category resets the content scroll position. Existing preferences, routines, click-only greetings and friendship behavior remain intact. Reminder headings and settings labels use shorter, plainer wording.

Little Neighbors is a curated offline shelf with Apricot (cat), Pippin (dog), Clover (bunny) and Juniper (fox). Search matches names, kinds and short descriptions; hearts save local favorites, with an explicit empty state. Meet opens an animation preview with rest, walk, happy, picked-up, tears and sleep moments, plus replay. Bring home selects the bundled companion, returns to solo mode and shows it at the existing position. Your little you remains saved and can be restored without reimporting artwork. Collection browsing and selection do not create images or send network requests.

Bunny and fox each have five six-frame sprite sheets: idle, walk-right (mirrored for left), happy, dragged and cry/recovery. Reminder props and sleepy overlays use the shared built-in renderer. The fox idle sheet received a background-only cleanup after alpha inspection found haze. Public prompts are recorded in studio-art-prompts.json. The asset check now checks both corners and cell-edge midpoints so translucent background haze cannot pass simply because the corners are clear.

Validation for the collection refresh: 56 tests pass and all 25 public artwork files pass corner, cell-edge and foreground checks. The signed release app was reviewed onscreen. Search for Clover, saving/unsaving a favorite, the Saved empty state, the Meet sheet, walking preview, bringing Clover home, restoring the personal character, switching Settings categories and opening the tidier Studio were exercised. The personal character was restored and test favorites cleared. The collection is local and curated; online submissions and community publishing are not implemented.


## Cozy sleep and tiny words

All four built-in neighbors now have dedicated six-frame sleep sheets: Apricot’s mint basket, Pippin’s lavender bolster bed, Clover’s padded nest and Juniper’s woodland basket. The animals rest on pillows under quilts, eyes closed throughout, with subtle progressive breathing. The renderer plays sleep at 1.7 fps and uses a cached comparison of opaque sprite baselines to keep the bed aligned with the normal desktop floor. Four small z letters drift upward, enlarge and fade; Reduced Motion uses a still pose and static zzz. The friendship pet uses the same beds.

**Settings → Sounds → Sleepy sounds** defaults on. It enables one soft synthesized sleepy hum on entering sleep, with a one-minute cooldown across both companions and no looping snore. **Tiny sound effects**, volume, quiet time and Quiet focus still apply. **Try bedtime** plays an eight-second preview without changing the schedule, and the collection’s Sleep preview and Again button can explicitly preview the sound. Existing personal packs keep their own bed artwork.

Default reactions are now **Eep! ✧** for pickup, **Boop! ✨** for a gentle landing, **Sniff… ♡** for a higher drop, and short Tickles/Hehe/One more pat responses. The old factory pickup phrase migrates to Eep; a user-written pickup phrase is retained. Small reaction bubbles measure the text and narrow to fit, while reminders and quick menus keep their full width.

Validation for cozy sleep: 57 tests pass, including sleepy-sound preference migration, preservation of custom pickup wording and the expanded resource families. All 29 public assets pass grid, corner/edge transparency and foreground checks; all four sleep sheets were visually reviewed. The signed release app was launched, Sleepy sounds and Tiny sound effects were confirmed on at the existing 35% volume, the compact “Sniff… ♡” bubble was observed, and Juniper’s Sleep preview showed the basket, quilt and drifting zzz. Personal artwork was restored after previewing. Subjective listening and long unattended bedtime behavior still need a manual check.


## Waving, hover smiles and softer drops

Clicking the primary companion now plays its hand-wave action for about 2.4 seconds, with a tiny excited bounce and sparkles. It does not open the greeting menu or show a greeting bubble. Existing optional clicked greeting audio remains controlled by Greeting on click and quiet/focus settings. **Right-click** opens Quick actions; the menu-bar heart and Command-comma still provide settings access. Imported animated people use their wave artwork, while all four built-in pets now have dedicated six-frame paw-wave sheets. Reduced Motion uses a still raised-hand/paw frame.

Hovering over the central character area for 160 ms produces a silent happy pose, with no click or rubbing required. Moving away clears it. This stays separate from the rubbing gesture, which can still earn a giggle. Click/drag/fall, reminders, active work/focus, sleep, quiet time and hidden/locked sessions take priority. The friendship pet also responds to clicks and hover, including when ball games are disabled.

Crying uses **actual release height**, not the maximum height reached while held. Releases at half the usable display height or lower remain gentle. Only heights strictly above 55% (with a 200-point minimum) produce tears. Raising the character high, lowering it, and then releasing near the floor does not cry. Both the primary character and friendship pet share the same display-relative rule. Gravity and floor alignment remain unchanged.

Validation for waves and hover: 62 tests pass, including a hover dwell without clicks, clearing the smile on exit or blocked activity, the exact crying threshold, half-display releases on different screen sizes and lowering before release. All 33 public assets pass transparency/grid checks; all four new paw-wave sheets were visually reviewed. The release build was launched with the existing personal character, and a click visibly raised his hand with sparkles and no greeting bubble. Right-click opened Quick actions and closing it returned to the companion. Native hover movement and physical dragging still need a hands-on check; their state and height rules pass the automated checks. The build script now stages signing outside synced Documents and verifies the copied bundle to avoid Finder metadata during assembly.

## One-second hover giggles

The earlier short silent hover smile is replaced by a full **one-second uninterrupted dwell**. Nothing affectionate plays before confirmation. Once confirmed, the character keeps giggling with hands or paws tucked close and floating pink hearts for as long as the pointer stays over it. Leaving immediately clears the hover pose, effects and dedicated hover audio; coming back needs a new full second. Reminders, work/focus, sleep, pickup/fall, quick actions, quiet time and hidden/locked sessions still take priority. Clicking plays the usual wave, then a fresh hover dwell can begin.

The personal character uses its existing approved expressive happy frames as a looping middle sequence, bypassing happy's one-shot recovery. Other imported packs can supply a dedicated `giggle` action; older happy sheets use the same compatible fallback. Apricot, Pippin, Clover and Juniper each have a new six-frame giggle sheet with paws held close throughout, rosy cheeks and crescent laughing eyes. No personal artwork was changed. Together pets pause following and incidental shared activities beneath the pointer so affection can continue uninterrupted.

Hover sounds use an independent player at 65% of the existing volume, one short original synthesized giggle every 2.4 seconds while confirmed. Tiny sound effects, Quiet focus and quiet time still apply; leaving stops the player. Reduced Motion shows a still expressive pose and static hearts. Settings → Behavior → **Try a giggle** previews five seconds without a text bubble; the collection's Giggle preview loops the paw animation and love effects.

Validation: 68 tests pass, including waiting through 999 ms, confirmation at one second, long sustained hover, exit/re-entry reset, blocked activity reset, spaced sound cues, continuously repeating dedicated giggle frames and compatible expressive-only playback for older one-shot happy sheets. All 37 public artwork assets pass grid, alpha-edge and foreground checks; all four new giggle sheets were visually reviewed. The prompts used with built-in imagegen are saved in studio-art-prompts.json, and the final sprites are bundled under Sources/TinyMe/StudioResources/default-*-giggle.png.

Native review: the new release was launched with the existing personal character. Settings' Try a giggle visibly showed hands beside cheeks, laughing eyes/mouth and floating hearts without a bubble. Apricot's Giggle preview showed tucked paws, smiling crescents, blush and love effects; the preview was closed without adopting a pet. The original personal character remains active. The native automation tool could not hold a pointer hover reliably, so the real pointer dwell/exit and subjective sound cadence still need a hands-on check; deterministic timing, reset, repetition and audio-cue checks pass.
