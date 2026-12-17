# Character Studio

Choose **My photo**, **Little cat**, or **Little dog**. Pocket Pixels is selected by default. Cats and dogs do not require a reference photo. A built-in pixel cat is the fresh-install default; a pixel dog is also available without installing the generator. Existing personalized artwork stays selected after upgrading.

## Styles

| Name | Finish |
| --- | --- |
| Pocket Pixels | Crisp pixel art |
| Paper Pop | Illustrated sticker |
| Cloud Plush | Soft fabric plush |
| Mini Muse | Rendered matte vinyl toy |
| Clay Charm | Handmade clay miniature |

Style selection changes the generation instructions for both the portrait and every animation. A 3D-style portrait is a rendered PNG, not a rigged 3D model. Public style samples are original generic kitten artwork created with Codex's built-in image generation tool; they do not predict the local model's output quality. Prompts are in `studio-art-prompts.json`.

## Creation providers

Choose **OpenAI · cloud** to use your own key stored in macOS Keychain, or **On this Mac · local** to use the existing local engine. OpenAI uses GPT Image 2.6 Sunburst by default and sends the selected reference and prompt to OpenAI only after paid-request confirmation. Model access and billing are separate from ChatGPT. See [OpenAI setup](openai-generation.md) for instructions, security, cost and validation details. The local workflow below remains available.

## In the app

1. Open Character Studio from TinyMe's menu.
2. Choose a subject. For a person, upload a clear JPG, PNG or HEIC photo under 20 MB. Keep the face visible and use good lighting.
3. Pick a style. Optionally choose an outfit, proportions, descriptive details, detail level or variation seed.
4. Expand **Set up on-device creation** and install the local engine once. This needs an Apple Silicon Mac and macOS 14+ for foreground extraction. No cloud API key is required.
5. Click **Create my little companion**. The first run downloads model weights; later runs reuse the local cache. Allow around 15 GB for model files, plus environment, temporary files and creations; keep at least 25 GB free. Downloads can fail or take time.
6. Check the draft's face, hair, colors and edges. Use a new variation or change details if needed. **Use this character** explicitly applies the still portrait. It does not replace a reviewed character automatically.
7. Once the portrait looks right, choose **Create 18 matching animations**. Every action uses that canonical portrait and its saved style recipe, even if the editor is changed later.
8. Review all poses with the preview menu before **Use this animation pack**. AI sheets may contain alignment or anatomy errors. This is an experimental local pipeline, not a guarantee of production-ready animation or exact likeness.

Portraits use 768 or 1024 pixels. Animation sheets use six 512×512 cells in a 1536×1024 grid. macOS Vision removes the foreground separately in each cell. The app rejects processing failures instead of silently applying a rectangular background. Missing or malformed model output leaves the desktop character intact. Stop creation terminates the inference process; setup completes as a separate installation step.

## Storage and privacy

Local copies of photos, generation logs, recipes, downloads and creations live in `~/Library/Application Support/TinyMe`, outside the public repository. Local creation uses Hugging Face only to download model files; reference photos are passed to a local process. OpenAI creation sends the chosen reference and prompt to OpenAI after confirmation; output and local snapshots remain saved on the Mac. Original photo snapshots are retained with creation jobs. Removing the studio's saved reference does not delete earlier job folders. The most recent completed draft and its recipe are restored after relaunch; job files remain on disk until removed from the saved-creations folder. Use **Show saved creations** to inspect them.

The isolated environment uses uv 0.11.3, Python 3.12 and MFLUX 0.24.0, with FLUX.2 Klein 4B at four-bit quantization. The setup script never uses sudo or modifies system Python. The app bundles no model weights. See [MFLUX's FLUX.2 guide](https://github.com/mflux-community/mflux/blob/main/src/mflux/models/flux2/README.md) for the underlying engine.

The built-in pixel pets have a six-frame idle loop, small reactions and reminder props. They are lightweight offline starters; full generated activity packs are a separate creation step.

## Development checks

On the development M5 Mac, the isolated installation, 1024-pixel local cat creation, photo-to-plush creation from a HEIC upload, foreground extraction, draft recovery, and process cancellation were exercised in the app. The portrait runs reported approximately 9–10 GB peak MLX memory; this is not a speed or memory promise for other Macs.

A six-cell animation sheet was generated and extracted, but visual review found invented accessories. Prompts were subsequently narrowed to each activity. A complete 16-action local pack and all 15 subject/style combinations have not been visually qualified. The photo-to-plush test also invented glasses, so accessory instructions were refined. Likeness and motion quality remain experimental. The existing reviewed personal pack was preserved.

Run `swift test` for the 62 routine, movement, preference, studio-recipe and mocked OpenAI checks. Run `swift scripts/check-studio-assets.swift` to check all thirty-three public style/default assets for grid dimensions, alpha at cell corners and visible foregrounds. These are structural checks, not a substitute for visual review.

New packs now include a seventeenth action, **Little tears**, with a brief pout and recovery. Existing 16-action packs remain compatible: TinyMe uses the pickup expression plus lightweight tear accents when no teary sheet is present. The original reviewed artwork is preserved.

All four built-in pets have six pickup poses with a soft upward gaze, hands or paws tucked close and one centered blink. New Studio packs use the same pickup directions. Applying a portrait or a pack saves its subject so cats and dogs can make their own calls. A new user starts with Apricot. Only that user’s applied artwork can replace the pet on their desktop.

Cry sheets now contain coordinated sad eyebrows, watery eyes, a sob, a cheek wipe and a relieved smile. Built-in pets play the six frames once at 2.2 fps. Imported/generated packs with a teary action use their own artwork without extra tear overlays; old packs retain the fallback. The reviewed personal pack gained only a private teary action, with its prior manifest backed up locally. Public pet sheets and prompts are bundled; personal art stays outside Git.

The home collection is now **Little Neighbors**. Character Studio opens from **Create a character** and **Create your own**. Creation provider and engine setup live under **Creation options**; the setup button expands these when needed. Imports remain in their disclosure. The collection preserves the saved personal artwork while switching to bundled companions.


Stroking a companion uses a dedicated **Cuddly giggle** action in newly generated 18-action packs, for people and pets in every style. The six frames keep hands or front paws tucked close. Personal characters smile between three short laughs. The reaction stops when the pointer rests or leaves. Existing packs remain compatible: the expressive middle of their happy sheet loops back and forth, even if happy is marked one-shot. The approved personal artwork is retained. The four bundled neighbors have separate giggle sheets; built-in imagegen prompts are saved in `studio-art-prompts.json`.
