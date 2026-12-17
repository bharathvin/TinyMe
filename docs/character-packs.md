# Character packs

A character pack is a local folder with `character.json` and transparent PNG images. Packs are data, not executable plugins. The Mac app plays them offline. Do not commit personal packs or reference photos; `.local/` is ignored.

## Manifest

```json
{
  "name": "My companion",
  "subject": "Little cat",
  "framesPerSecond": 4,
  "animationFrameRates": { "idle": 6, "work": 4, "sleep": 2 },
  "animations": {
    "idle": ["idle.png#0,0,3,2", "idle.png#1,0,3,2"],
    "work": ["work.png#0,0,3,2", "work.png#1,0,3,2"],
    "sleep": ["sleep.png#0,0,3,2", "sleep.png#1,0,3,2"]
  }
}
```

This abbreviated example loads three action types. A complete personalized pack has 18 actions including `idle`, `wave`, `water`, `meal`, `stretch`, `exercise`, `read`, `work`, `sleep`, `celebrate`, `happy`, `giggle`, `curious`, `dragged`, `landing`, `teary`, `walk-right`, `walk-left`. The `focus` activity maps to `work`. Unprovided activity types use `idle`.

A frame address is either a plain PNG filename or `filename.png#column,row,columns,rows`. Coordinates start at the top-left, with zero-based column/row indices. A 1536×1024 sheet divided into three columns and two rows yields six 512×512 frames. The renderer extracts tiles in memory; source artwork stays intact.

All decoded frames must have matching dimensions and alpha channels. Images must be at most 2048×2048 and 8 MB each, with at most 32 million total source pixels, 180 unique frame addresses, and 60 playback entries per action. Frame rates are 1–30. Nested paths, absolute paths and symlinks outside the chosen pack are rejected. Only referenced images and the manifest are copied into app storage. Check transparency visually: an alpha channel alone does not prove that a background is clear.

Repeat a frame address to hold a pose, such as keeping the open-eyed idle frame for several seconds before a short blink. Use slower playback for reading, stretching, meals and sleep. Every activity change restarts its animation. Optional `oneShotAnimations` lists actions that play once and hold their last frame, such as happy, curious and landing. Character Studio has a Replay expression button. Wandering requires both walk directions in an imported pack, so an older pack does not slide its idle pose across the desktop. Reduced Motion uses a still frame.

The optional `subject` field selects the default greeting. Use `My photo`, `Little cat` or `Little dog`. Packs without this field use the personal greeting. Cat and dog packs keep their pet calls and effects.

Six-frame personal sheets follow the voice timing. In `giggle`, start with hands at the cheeks and a closed-mouth smile. Draw a small laugh, a wide laugh, a central smile, a softer laugh and a tilted wide laugh. TinyMe plays the poses in time with the three audible beats, then holds the smile between laughs. In `teary`, use a pout, an eyes-closed sob, a bigger sob with hands raised, a quiet watery-eyed look, a cheek wipe and a relieved smile.

For a six-frame `dragged` sheet, draw the poses in reading order. Start centered, swing the feet a little left and then farther left, blink at center, then swing a little right and farther right. The app handles the return swing, the blink timing and the gentle settling motion. Keep the top of the head stable and the hands or paws close to the chin. A still preview uses the centered open-eyed pose.

## Identity and expression

`CharacterAction` defines the common action contract for every person. First create and review one canonical identity, then use that same reference for every sheet. Do not regenerate a new face from a text description for each pose. Preserve face structure, hair, skin tone, clothing, canvas scale, and foot baseline. Keep props and furniture within their tile.

Expressions should fit the action: relaxed idle, warm wave, content meal, focused exercise, eyes following a page for reading, concentration at a seated desk, and relaxed closed eyes in bed. Work uses over-ear headphones; exercise may use wireless earbuds. Sleep has a bed, pillow, quilt, breathing and zzz. The app exports this same brief for any user's reference photo.

Generation and import are separate. Choosing a reference photo does not currently invoke an AI model. Full automatic photo-to-pack creation requires a generator, background/alpha processing, consistent frame alignment, and quality review. The current UI reports this limitation explicitly.

## Future mobile support

PNG images, JSON manifests, and action names are platform-neutral. A future phone app can reuse these assets and schema. Platform-specific scheduling, notifications and UI still need implementation; the existing Mac overlay should not be assumed to work on phones.

## Runtime reactions

Walking, drag, landing and click reactions are display states layered over the actual reminder/focus activity. A drag reaction does not dismiss a reminder or reset a focus timer. Current reminder text remains available. Expression peaks use facial and body changes; missed tasks never trigger sadness or punishment.
