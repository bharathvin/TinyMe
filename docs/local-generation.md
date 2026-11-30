# Local generation investigation

Status: experimental local generation is integrated into Character Studio. The isolated engine is installed on the development Mac; see [character-studio.md](character-studio.md) for the current workflow and validation limits. The first run downloads model weights. The evaluation checklist below remains the quality bar for production readiness.

The initial candidate is [MFLUX](https://github.com/mflux-community/mflux), an MLX-native runtime for Apple Silicon, with [FLUX.2 Klein 4B](https://huggingface.co/black-forest-labs/FLUX.2-klein-4B). The model card lists multi-reference image editing and Apache-2.0 licensing. The runtime currently requires Python 3.11 or newer. A smaller quantized model is the starting point; do not assume all supported models fit a typical laptop.

[MFLUX's FLUX.2 guide](https://github.com/mflux-community/mflux/blob/main/src/mflux/models/flux2/README.md) documents photo-conditioned editing, quantization, and memory options. It estimates about 15 GB of original 4B weights; saved quantized variants can be smaller. Quantization reduces memory, but first-load and decode peaks also matter. Avoid claiming a particular speed or quality before a benchmark on the target machine.

## Evaluation sequence

1. Install an isolated modern Python environment and pin a tested MFLUX release.
2. Download only the chosen 4B model, keeping weights and caches outside Git.
3. Generate one small photo-conditioned canonical character; compare facial structure, hair, skin tone and outfit with the source.
4. Generate one six-frame action sheet using the approved canonical image as a reference. Test alignment and whether the face stays consistent.
5. Solve background removal/alpha explicitly. FLUX output must not be assumed to contain true transparency just because a prompt requests it.
6. Inspect all frames at desktop size, benchmark peak memory and elapsed time, and record model, seed, prompt and version.
7. Validate the integrated asynchronous jobs, cancellation, draft review and 17-action output against the same standard. Do not automatically apply unreviewed output.

Local inference avoids a per-image cloud API charge but requires downloads, storage, memory, processing time and electricity. It does not guarantee the likeness or sprite quality of the artwork generated in chat. It also does not automatically serve phone users without a capable Mac. A future mobile version can play existing packs offline while generation remains a separate product decision.

Keep the existing imported character working during experiments. Never replace a reviewed pack automatically with unreviewed model output.
