# ADR 0012: Optional AI assistant and speech, without a provider

Status: Accepted (foundation); provider choice deferred to the owner. Date: 2026-12-30. Phase 03.

## Problem

Phase 03 lists AI explanations, sentence translation, grammar help, example generation, speech recognition and pronunciation assessment. No provider, model, key or budget is chosen, and the app must stay complete offline.

## What the SDK already provides (sdk-v0.10.0)

- `AiProviderAdapter` (with `isCloud`), `DefaultAiEngine` that refuses a cloud request without consent, JSON-schema validation of every answer, and `AiContent` typed as AI-generated and unverified, separate from every dictionary entity.
- `ConsentStore` (grant and withdraw with time), `AsrService`, `PronunciationAssessor`, capability discovery (`SdkCapability`).

## Decision

1. **No new AI layer in the app.** `lib/core/sdk/assistant.dart` adds only:
   - a fixed task catalog (`explain_in_context`, `translate_sentence`, `explain_grammar`, `generate_examples`) with one output schema (`text`, optional `notes`), checked by the SDK;
   - a timeout (20 s default) and stable failure reasons (`no-assistant`, `consent-required`, `invalid-answer`, `timeout`, `provider-failed`);
   - `AssistAnswer`, always `isAiGenerated`, carrying provider and model for the label.
2. **Consent persists** in `consent.json` (`FileConsentStore`), registered with the SDK on every start, so a cloud provider can never send text before the user agreed; the latest grant or withdrawal wins. A test shows that nothing reaches a cloud provider before consent and after withdrawal.
3. **No provider ships and no assistant control is shown.** `LookupGateway.open(aiProvider:)` is the single integration point. Whatever provider is chosen later must come with: a consent screen naming the provider and the data sent, an "AI-generated, not checked" label on every answer, a link back to the dictionary entry, and an update of the privacy policy and the store Data safety answers.
4. **Speech**: no recognizer is added now.
   - Windows has `Windows.Media.SpeechRecognition` (offline with installed speech languages); Android has `SpeechRecognizer` (offline only with downloaded models). Both need the microphone permission or capability, which changes the store declarations and the privacy policy.
   - Speech recognition is not pronunciation assessment: a transcript says what was heard, not how well it was said. An `PronunciationAssessor` needs phoneme-level scoring (an on-device model or a cloud service), so it waits for the provider decision.
   - What works now: recordings and device voices (Phase 01), and listening practice through the pronunciation button in review and reading mode.

## Options for the owner

| Option | Offline | Cost | Privacy |
|---|---|---|---|
| Local model through an on-device runtime (for example a small instruction model) | Yes | None per request; 0.5 to 4 GB download | Stays on the device |
| Cloud API (OpenAI, Anthropic, Google) with the user's own key | No | Paid by the user | Text sent to the provider, after consent |
| Cloud API paid by the project | No | Recurring | Same, and a backend to hold the key |

## Consequences

- Adding a provider is an adapter class plus UI; the safety rules above are already enforced by the SDK and tested here.
