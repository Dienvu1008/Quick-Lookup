# Phase 01: Universal Dictionary

Objective: the first complete, usable, publishable Quick Lookup. After this phase the product goes to Google Play and the Microsoft Store.
Entry criteria: Phase 00 documents approved, spikes S1 to S5 of the [implementation plan](../planning/phase-01-implementation-plan.md) passed or re-scoped.

## 1. Scope and cut lines

| Capability | In Phase 01 | Condition |
|---|---|---|
| Search, autocomplete, entry view, tap-to-lookup | Yes | none |
| Context-aware lookup | Yes, as "ranked candidates with sentence shown" | SDK relevance is weak (see [discovery](../planning/phase-00-discovery.md)); no automatic sense claims |
| Pronunciation playback (recorded, TTS fallback) | Yes | Android and Windows device audio verified |
| Saved words, collections, tags, notes, history, backup | Yes | none |
| Windows hotkey popup and clipboard lookup | Yes | Spike S1 passes |
| Windows middle-click lookup | Only if Spike S2 passes; off by default, modifier required | Otherwise moved to a point release |
| Android share target and selection-menu entry | Yes | none |
| Android Quick Settings tile | P1 | Ships if it does not delay the release |
| Android overlay or floating bubble | No | Needs `SYSTEM_ALERT_WINDOW`, extra Play review and battery cost. Later, based on demand |
| Browser extensions | No | Phase 04. A browser can already use Share (Android) and the hotkey (Windows) |
| Flashcards, FSRS, relations, OCR, AI | No | Phases 02 and 03 |

## 2. Platform feasibility

Full analysis: [Platform integration](../architecture/platform-integration.md). Summary of what is feasible, restricted or unsuitable:

| Feature | Windows | Android |
|---|---|---|
| Global hotkey | Feasible (`RegisterHotKey`), spike S1 | n/a |
| Clipboard lookup | Feasible | Feasible only while the app is in the foreground (platform restriction) |
| Selected-text lookup from other apps | Feasible: UI Automation, or simulated copy with clipboard restore. Limits: elevated windows, some apps | Feasible through `PROCESS_TEXT` menu and Share. No permission needed |
| Middle-click | Feasible with a low-level mouse hook. Conflicts with browser behavior. Opt-in only | n/a |
| Always-on-top popup near cursor | Feasible, spike S1 | Overlay only with a special permission; not in Phase 01 |
| Background clipboard watching | Possible but privacy-sensitive; off by default | Not available to normal apps |

## 3. Acceptance criteria

Each criterion is testable. IDs map to the testing strategy.

| ID | Criterion |
|---|---|
| A-01 | Fresh install on Windows 11 and on an Android 12+ phone reaches the main screen after dataset preparation; the progress screen shows determinate progress; the second start reaches the main screen in 3 s or less on the reference devices |
| A-02 | With the real packs, search in each of en, vi, de, zh returns the expected top result for the 40-word golden list in the test plan |
| A-03 | Lookup of the 20 golden sentences returns the expected candidate set, including `give up`, separable `anrufen`, compound `Wohnungsschlüssel`, `学习` with its characters |
| A-04 | Entry view shows senses, translations in vi and en (indirect ones labeled), examples, forms, IPA, and a source link for the displayed record |
| A-05 | Pronunciation plays a recording when the audio pack has one; otherwise device TTS; failure shows a message and never freezes the UI |
| A-06 | Save, collection, tag, note, history, delete and clear work; data survives app restart, app update and pack repair |
| A-07 | Backup file restores on a clean install; the restored count equals the exported count |
| A-08 | Removing the `de-core` file makes de, de-ext, de-audio and de-media unavailable with a clear message; en, vi, zh keep working |
| A-09 | Flipping a byte in a pack is detected on the next verification and handled as in A-08 |
| A-10 | In airplane mode every P0 use case passes |
| A-11 | Windows: hotkey lookup of selected text works in Notepad, Edge, Chrome, Adobe Reader or equivalent PDF viewer, Word, VS Code; popup visible within the target latency; Esc dismisses and returns focus |
| A-12 | Windows: no crash or hang after 8 hours resident, with memory growth under the target |
| A-13 | Android: Share from Chrome and from a messaging app opens the entry; the selection-menu entry appears in Chrome and a PDF reader |
| A-14 | Credits screen lists every source returned by `dataSources()` and the required license texts; CC BY-SA 4.0 statement visible |
| A-15 | Performance, memory, APK/MSIX size, and accessibility targets are met on reference devices |
| A-16 | Store checklists in the distribution documents are complete for both stores |

## 4. Definition of done, in four stages

The assignment requires clear separation of these stages.

1. **Technical completion.** All P0 requirements implemented; automated suites green in CI; no open P0/P1 defects.
2. **Internal release readiness.** Signed release builds installed on the reference devices; real-pack verification script passes; manual test plan executed and signed off; performance and memory measured on the reference devices; closed-test feedback addressed.
3. **Store submission.** Store listings, privacy policy, data safety form, content rating, screenshots and declarations complete; builds uploaded to Play (closed then production) and Partner Center.
4. **Store approval.** Reviews pass. This depends on the stores and is outside the project's control. Plan for at least one rejection cycle.

## 5. Reference devices (to be confirmed by the owner)

| Role | Device |
|---|---|
| Android primary | Galaxy Note10+ SM-N975F, Android 12 (already benchmarked by LKP) |
| Android low-end | An older 3 to 4 GB RAM device with Android 10 or 11, if available (OQ-6) |
| Windows | This development machine (Windows 11 Pro 23H2, SSD) and one lower-spec machine |
