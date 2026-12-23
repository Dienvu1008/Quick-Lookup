# System architecture

Decision record: [ADR 0003](../decisions/adr-0003-application-architecture.md). Status: Proposed.

## 1. Responsibilities

| LKP (through `lexicon_sdk`) | Quick Lookup |
|---|---|
| Lexical data model and Knowledge Database | UI, navigation, theming, localization of the UI |
| Search, autocomplete, lookup, tokenization, language strategies (German, Chinese) | Floating popup, global hotkey, tray, share target, tile, deep links |
| Learning engine: saved items, collections, history, flashcards, SRS | Application settings and onboarding |
| User Database and its migrations, backup export and restore | Dataset delivery: bundling, asset packs, first-run preparation, repair UI |
| `PackManager`, catalog parsing, checksum verification, pack problems | Store packaging, signing, listings, privacy policy |
| Speech interfaces (TTS, ASR, assessment) and provider chain | Native TTS adapter (`flutter_tts`), audio clip playback |
| Attribution and license data (`dataSources`, license texts) | Credits and Licenses screen |
| Optional AI adapter interface and consent store | Consent UI (Phase 03) |

## 2. Layers

```text
┌───────────────────────────────────────────────────────────────┐
│ Presentation: feature screens and widgets (Flutter)           │
│   lookup · search · vocabulary · history · settings ·         │
│   datasets · credits · onboarding                             │
├───────────────────────────────────────────────────────────────┤
│ Application: Riverpod providers, view models, navigation      │
├───────────────────────────────────────────────────────────────┤
│ Services (interfaces)                                         │
│   DictionaryService · VocabularyService · PackService ·       │
│   SpeechService · CreditsService · SettingsService            │
├──────────────────────────────┬────────────────────────────────┤
│ SDK gateway (core/sdk)       │ PlatformIntegration (core/     │
│   wraps LexiconSdk           │   platform)                    │
│   maps Result → UI states    │   Windows C++ · Android Kotlin │
├──────────────────────────────┴────────────────────────────────┤
│ lexicon_sdk (git dependency)  →  LKP internal packages        │
└───────────────────────────────────────────────────────────────┘
```

Dependency direction is downward only. Features never import another feature's internals; they share `core/` and the service interfaces.

## 3. Module map

| Module | Responsibility | Notes |
|---|---|---|
| `core/sdk` | Build and own the single `LexiconSdk`. Map `Result<T, LkpError>` to a UI-level `Outcome` (data, empty, unavailable, failed with message and retry) | Only place that imports `lexicon_sdk` besides model files that use re-exported value types |
| `core/platform` | Interfaces and fakes for hotkey, selection capture, popup window, share intake, deep links, tile | Implementations selected by `defaultTargetPlatform` |
| `core/storage` | App support paths, settings JSON, pack directory resolution | `path_provider` |
| `core/logging` | Leveled file logger and `LkpLogger` adapter. Never logs lookup text | |
| `features/datasets` | First-run preparation, status, repair, Android language manager | Uses `openBundledPacks`, `packProblems`, PAD bridge |
| `features/search` | Query box, autocomplete, results list, scope chips | Debounce 120 ms; scoped by default |
| `features/lookup` | Entry view, candidates, popup layout (compact and full), tap-to-lookup text | The popup and the full screen share widgets |
| `features/vocabulary` | Saved items, collections, tags, notes, backup and restore | `sdk.learning` |
| `features/history` | Lookup history with clear and off switch | |
| `features/settings` | Settings pages | |
| `features/credits` | Sources, licenses, notices, app version, SDK version, dataset release | |
| `features/onboarding` | Display languages, pack install choices, permission explanations | |
| `windows/runner` (C++) | Hotkey, tray, clipboard capture, popup window style, optional mouse hook | Exposed by method and event channels |
| `android/app` (Kotlin) | Intent filters, `TileService`, PAD bridge, deep link routing | |

## 4. Key flows

**Hotkey lookup (Windows).** The runner receives `WM_HOTKEY` → captures selection (UI Automation or simulated copy with clipboard restore, falling back to current clipboard text) → sends text and cursor position over the event channel →
Dart `LookupController` tokenizes, calls `sdk.lookupToken`, records history (if enabled) → popup window shows compact entry → Esc or focus loss hides the window and returns focus to the previous foreground window.

**Share lookup (Android).** `MainActivity` receives `ACTION_SEND` or `ACTION_PROCESS_TEXT` → the Kotlin layer passes the text to Dart through an initial-intent channel → router opens `/lookup?q=...` → same `LookupController`.

**Startup.** Resolve pack directory → `openBundledPacks` with `appVersion` = app build → if first run for this version, show preparation screen (determinate progress is not provided by the SDK today; the UI shows an indeterminate bar plus elapsed time and the pack count; see L3 in [SDK integration](sdk-integration.md#6-proposed-lkp-tasks-not-done)) → build `LexiconSdk` with TTS and audio player → expose through Riverpod.

## 5. State management

Riverpod providers: `sdkProvider` (AsyncValue), `settingsProvider`, `searchQueryProvider` + `searchResultsProvider` (family by scope), `lookupProvider(request)`, `savedItemsProvider`, `collectionsProvider`, `historyProvider`, `packStatusProvider`. Immutable view-state classes; no global mutable singletons outside `core/`.

## 6. Error handling

Every SDK call returns `Result`. The gateway converts it to one of: data, empty, `CapabilityUnavailable` (for example an uninstalled language), `PackProblem` (names the pack and cause), `Failure` (logged without user text, shown with Retry). The root `ErrorWidget.builder` and `PlatformDispatcher.onError` write to the local log and show a recoverable screen. Crash reports stay local in Phase 01; users can copy a diagnostic bundle (no lookup text) into an email.

## 7. Performance monitoring

A debug-and-profile `PerfProbe` records popup time-to-visible, search latency and memory samples into the local log. A benchmark app target runs the same measurement scripts as CI release verification. See [performance requirements](../engineering/performance-requirements.md).

## 8. Testing seams

SDK gateway and platform interfaces have fakes. The SDK's `testing.dart` sample releases provide small real SQLite packs for widget and integration tests ([testing strategy](../engineering/testing-strategy.md)).

## 9. What is deliberately not built

A repository per table, a use-case class per button, a plugin framework, a custom state library, a second dictionary model, a feature-flag service, remote config, analytics.
