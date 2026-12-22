# ADR 0003: Flutter application with a feature-first structure and thin native platform modules

Status: Proposed (Phase 00). Date: 2026-12-22. Detail: [System architecture](../architecture/system-architecture.md), [Platform integration](../architecture/platform-integration.md).

## Problem
Choose the application stack, the module structure and where native code is needed. The key product value (system-wide lookup)
depends on operating-system features that Flutter does not provide.

## Alternatives
| Option | For | Against |
|---|---|---|
| A. Flutter app (Dart) + native Windows C++ and Android Kotlin modules behind platform channels | Reuses the Dart SDK directly (no bridge); one UI codebase; LKP's reference client already proves the stack on both targets; native code limited to OS hooks | Two native languages to maintain; Flutter desktop windowing is the weakest part |
| B. Native apps (WinUI 3 + Kotlin) with an embedded Dart engine or a rewritten data layer | Best OS integration | The SDK is Dart-only. Would need a Dart service process or an FFI/IPC layer. Duplicates UI. Much higher cost |
| C. Flutter UI only, with community plugins for hotkey, tray and windows | Least native code | Plugin quality varies; some gaps (selection capture, low-level mouse hook) have no plugin. Risky for the core feature |
| D. Two processes on Windows: a tiny native resident helper (hotkey, hook, tray) and the Flutter app | Resident memory stays small; Flutter starts on demand | Two executables in one MSIX; IPC; more moving parts. Consider only if the single-process memory budget fails |

## Decision
**A**, using packages for the parts they do well and native code only for what they do not.

- **UI and logic:** Flutter and Dart, single application package, feature-first folders: `lookup`, `search`, `vocabulary`,
  `history`, `settings`, `datasets`, `credits`, `onboarding`. Shared code in `core/` (platform interfaces, logging, errors).
- **State management:** Riverpod (`flutter_riverpod`). Navigation: `go_router`. Both are mainstream and testable; exact versions are chosen
  at implementation time after checking the current releases.
- **SDK access:** one `LookupGateway` class in `core/sdk/` wraps `LexiconSdk`. Features depend on small interfaces (`DictionaryService`,
  `VocabularyService`, `PackService`, `SpeechService`, `CreditsService`) implemented over the gateway. No feature touches `LexiconSdk` directly.
  This is the only abstraction layer. No repository-per-table, no use-case classes without a reason.
- **Platform abstraction:** a `PlatformIntegration` interface (`SelectionSource`, `HotkeyService`, `PopupWindow`, `ShareIntake`) with a Windows
  implementation (C++ in the Flutter runner, exposed by method and event channels), an Android implementation (Kotlin), and a fake for tests.
- **Windows native module:** `RegisterHotKey` global hotkey, tray icon, clipboard capture, always-on-top popup control, optional low-level mouse hook,
  optional UI Automation selection reading. Spikes decide what ships ([platform integration](../architecture/platform-integration.md)).
- **Android native module:** `ACTION_PROCESS_TEXT` and `ACTION_SEND` activity filters, a `TileService`, deep-link handling, and a Play Asset Delivery
  bridge that returns pack folders.
- **Settings:** a small JSON settings file in the app support directory. User vocabulary and history stay in the SDK's User Database.
- **Logging:** a leveled logger to a rotating local file, off by default for user text. It implements `LkpLogger` for SDK events. No text of lookups is logged.

## Consequences
- Native code is small and isolated, so it can be spiked, replaced, or moved to a helper process (option D) without touching features.
- The first implementation task is a spike on the riskiest native pieces, before UI work ([Phase 01 plan](../planning/phase-01-implementation-plan.md)).

## Assumptions
Flutter Windows can host the popup in the main engine by changing window style and position. **Confirmed by [spike S1](../spikes/s1-windows-popup.md)** for Notepad and Edge: a warm, off-screen-parked tool window with a foreground-lock retry met the latency, focus and memory targets. OQ-4 (helper process) is not needed unless the soak test fails.

## Revisit when
The Windows spike fails the popup latency or memory targets in [performance requirements](../engineering/performance-requirements.md), or Flutter windowing changes make a second window practical.
