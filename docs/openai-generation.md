# OpenAI and local creation

TinyMe supports two explicit providers in Character Studio. Changing providers does not change the current desktop character. OpenAI is the initial selection for this integration; Pocket Pixels is still the default art style.

## Try your own OpenAI key

1. Open TinyMe → Character Studio.
2. Choose **OpenAI · cloud** under **Choose your creation engine**.
3. Select **Sunburst · detailed edits** (`gpt-image-2.6-sunburst`). Flare (`gpt-image-2.6-flare`) is an optional faster alternative.
4. Paste your own API key into TinyMe's secure field and choose **Save in Keychain**. Do not paste your key into chat, source code, a shell command, or GitHub.
5. Choose **Check model access**. This checks the model endpoint without sending a photo or generating an image. It confirms model visibility, not that image generation or API billing will succeed. API access or organization verification may still be required.
6. Choose My photo, Little cat or Little dog and a style. For a person with existing artwork, **My current desktop character** is initially selected as the likeness reference. Choose **My uploaded photo** to use the saved photo instead. Uploading a new photo selects that photo automatically.
7. Choose medium or high quality under Quality & variations. Both OpenAI portrait options use 1024×1024 pixels. OpenAI does not use the local variation seed.
8. Click Create and review the cloud disclosure. Confirm **Generate 1 image (paid)** to send one request. Check the new draft before applying it.
9. After approving likeness, you can request 17 matching animation sheets. This requires a separate confirmation for up to 17 paid sequential requests. Sheets are 1536×1024, six cells each, and use the saved canonical draft as the reference. Review all actions before applying the pack.

This chat's image-generation tool does not expose its exact underlying model ID. GPT Image 2.6 Sunburst was selected by the user as the API model to try. Neither an exact model match nor identical results are promised. Using the approved desktop character as a reference helps preserve the existing design but does not guarantee likeness or motion consistency.

## Cost and cancellation

Saving a key does not create an image. The model-access check is a metadata request. Creation uses the user's OpenAI API account and is billed separately from ChatGPT. There are no automatic paid retries, hidden fallback providers or background generations. Cancel stops the active client request and prevents subsequent animation requests; a request already received by OpenAI may still be processed and billed. A network timeout also does not prove that the provider did not process or bill the request. The UI reports image counts, not a guaranteed dollar price.

See [OpenAI image generation](https://developers.openai.com/api/docs/guides/image-generation), [the Images edit endpoint](https://developers.openai.com/api/reference/resources/images/methods/edit), and [current pricing](https://developers.openai.com/api/docs/pricing).

## Key and photo handling

The user-owned key is stored as a generic password in macOS Keychain, accessible when unlocked and limited to this device. It is not written to UserDefaults, the creation recipe, engine log or repository. TinyMe does not read keys from environment variables or other applications. The key is sent only in the Authorization header to the fixed `https://api.openai.com/v1/` endpoint. The production URLSession uses ephemeral storage, no cookie or credential store, no disk cache and refuses redirects. Raw API errors are not displayed or logged because they could echo request content.

For a person, cloud creation sends the selected reference image and prompt to OpenAI. Animal creation sends the description; animation jobs send the canonical character and action prompt. The cloud reference is normalized to PNG with a maximum edge of 1536 pixels; the original photo stays unchanged. Output images, reference snapshots, recipes and non-secret provider/model receipts remain in TinyMe's local Application Support folder. OpenAI's own retention policies apply to the data it receives; local storage does not mean the cloud provider retains nothing.

Returned transparent PNGs retain their original alpha. If output is opaque, macOS 14+ foreground extraction is attempted. Dimensions and image decoding are validated before making a draft. A failed request never replaces the installed character. Access errors distinguish authentication, billing/quota, rate limits, model availability, organization permissions and provider failures.

**Remove key** removes this app's saved Keychain item after confirmation. It does not revoke the key at OpenAI. Use the provider dashboard to revoke it if needed.

## Local provider

Choose **On this Mac · local** to keep using the existing MFLUX engine. Its setup and cache remain intact; no OpenAI key is required. Local creation sends no photo to OpenAI. Model downloads still use the network. See [the Character Studio guide](character-studio.md).

## Public distribution

This is a bring-your-own-key desktop integration: each person uses their own key and billing account. Never include the developer's key in a distributed app or GitHub release. A public service funded by the developer needs a separate authenticated backend, spending controls and an appropriate privacy flow.

## Validation

The test suite includes mocked generation/edit payloads, canonical PNG references, selected model and quality, transparent output, a no-image model access check, invalid-key rejection, safe billing/auth/model errors, cancellation, no automatic retries, and malformed-output rejection. These checks make no real OpenAI calls and do not verify actual provider output quality or billing access. A live image test remains dependent on the user adding their key in TinyMe and explicitly starting generation.
