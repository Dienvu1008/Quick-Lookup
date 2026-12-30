# Phase 01 implementation plan

Ordered work packages. Each has an exit test so progress is observable. Effort is relative (S small, M medium, L large) and will be replaced with measured numbers after step 0.
Work happens on feature branches with pull requests. Do not merge without the required checks.

## Step 0: Spikes (kill or confirm the risky assumptions)

Run in this order. Spikes live in `spikes/` branches or the `experiments/` folder and are deleted or promoted when done. Details of S1 to S7 are in [platform integration](../architecture/platform-integration.md#4-spikes).

| Spike | Size | Blocks |
|---|---|---|
| S7 TTS and recorded audio audible on both platforms | S | Pronunciation. **Android done, audibility confirmed 2026-12-22** ([results](../spikes/s3-s7-android.md)); Windows not started |
| S3 Play Asset Delivery with SQLite packs on the Galaxy Note10+ | M | Android dataset design. **Done in local-testing mode; works** ([results](../spikes/s3-s7-android.md)); repeat on a Play internal track |
| S4 MSIX with packs: installed open, install and update time | M | Windows dataset design. **Partly done in S5**: 1,431 MB package, 63 s install, opens in place; update and delta not measured |
| S1 Popup window from one Flutter window | M | Windows UX architecture. **Passed** for Notepad and Edge: content p95 175 ms over 200 trials, focus 200/200 ([results](../spikes/s1-windows-popup.md)) |
| S5 MSIX full-trust certification dry run | M | Windows store path. **Local part passed**: WACK PASS, installs into WindowsApps, packs open in place ([results](../spikes/s5-msix.md)); Partner Center dry run pending |
| S2 Middle-click hook | S | Optional feature |
| S6 Android PROCESS_TEXT, share target, tile, clipboard | S | Android UX. **Passed** ([results](../spikes/s6-android-intake.md)): selection menu and tile + clipboard work; Adobe Reader shows no entry; chat apps cannot share text |

Exit: a one-page result per spike appended to [phase-00-discovery](phase-00-discovery.md) or a new `docs/spikes/` note, and the ADRs updated.

## Step 1: Project foundation (M)

1. Create the Flutter app (`flutter create`, org and id from OQ-3), `analysis_options.yaml`, localization setup (ARB en, vi), theme.
2. Add the `lexicon_sdk` git dependency on the chosen tag. Commit `pubspec.lock`.
3. `tool/check_boundaries.dart` (imports and pubspec rules) with tests.
4. CI foundation per [CI/CD strategy](../engineering/ci-cd-strategy.md): PR, main, nightly, release workflows, caching, gate jobs, repository ruleset on `main`.
5. `docs/compatibility.md`.

Exit: CI green on an app that opens the SDK with sample packs and shows "N packs".

Status (2026-12-23): app created (`com.dienvu1008.quicklookup`, Dart package `quicklookup`), Riverpod, en/vi localization, SDK gateway with `Outcome` states, boundary check with tests, CI for the app, compatibility table, Apache-2.0 license. 16 tests pass locally (real SDK on sample packs). The Windows release build opened the 16 real packs: first start 44 s including verification, later starts immediate. `go_router` is deferred to step 3, when there is more than one screen.

## Step 2: SDK gateway and dataset manager (L)

1. `core/sdk` gateway, `Outcome` mapping, logging adapter, TTS adapter and clip player.
2. Pack directory resolution per platform; first-run preparation screen; `packProblems` UI and Repair.
3. Android PAD bridge (Kotlin) and the language manager; Windows pack directory beside the executable.
4. Integration tests with sample packs; a local script runs the same checks against the real packs.

Exit: A-01, A-08, A-09 pass with real packs on both platforms.

Status of step 2, part a (2026-12-23): device voice provider (`DeviceVoice` over `flutter_tts`), recording player (`ClipPlayer` over `audioplayers`) and local log (`AppLogger`, a sanitizing `LkpLogger`) are wired into the gateway. Pronunciation goes through the SDK chain: recording first, device voice otherwise, a missing voice reported as such. Finding: the SDK chain calls the device voice only when `listVoices` is non-empty; the spike adapter returned an empty list, so the device voice would never have been used through the SDK. Part b (2026-12-24): Play Asset Delivery modules and channel, linked pack view, language manager, repair, automatic request of fast-follow packs. Verified on the phone in local-testing mode with three defects found and fixed ([record](../verification/phase-01-step-2-android.md)). Exit criteria A-01 and A-08 are met in local testing; A-09 (damaged pack) is covered by a widget test only; real Play delivery is pending a Play Console account.

## Step 3: Search and entry view (L)

Search box with scope chips and autocomplete, results list, entry view (senses, translations, examples, forms, IPA, audio, illustration, source link), tap-to-lookup text, candidate chooser. Widget tests with sample packs; golden list tests with real packs.

Exit: A-02, A-03, A-04, A-05.
Status (2026-12-24): search screen (scope chips, debounced search and autocomplete, base forms of inflected queries first), entry screen (all entries of a headword, main entry first; translations grouped by language with indirect ones labelled; up to 8 senses with translations and examples, the rest on request; corpus examples; forms; IPA; pronunciation; pictures; source), tap-to-lookup sheet, status screen, `go_router` routes. Golden runs on the real packs (`test/golden`, tag `real-packs`): A-02 40/40, p50 201 ms; A-03 19 of 20 plus one known LKP gap (`looked`, task L9); building the entry of `house` or `bank` takes 0.5 to 0.8 s. A-04 and A-05 are covered by widget tests on sample packs; on real packs indirect translations appear for German and Chinese words without a Vietnamese one (`anrufen`, `研究`).

## Step 4: Vocabulary, history, backup (M)

Save, collections, tags, notes, history with switch, backup and restore, orphan display. Migration and restart tests.

Exit: A-06, A-07.
Status (2026-12-24): bookmark per meaning on the entry screen; Saved words screen (tag filter, collections tab), saved word page (note, tags, collections, delete, open entry; a word whose sense is not in the installed packs shows its snapshot and a notice), collection page (rename, delete), History screen (recording switch, delete, clear; searches and tap-to-lookup are recorded with their sentence), backup export and restore through the system file dialogs (`file_picker`), Android Auto Backup of `user.sqlite` only. A-06 and A-07 are covered by tests on sample packs: restart, a new pack set on the same data directory (repair or update), a removed pack, restore on a clean install with equal counts, a non-backup file rejected without change. Auto Backup still needs a device check (`adb shell bmgr`).

## Step 5: Windows system-wide lookup (L)

Native module (hotkey, tray, selection capture, popup), settings for hotkey and capture method, start at sign-in, optional middle-click (per S2), crash-safe clipboard restore.

Exit: A-11, A-12.
Status (2026-12-24): one window is the app, the popup and the resident tray window (C++ runner: `flutter_window.cpp`, `selection_capture.cpp`, `startup.cpp`); hotkey with Settings (modifiers and key, conflict reported), selection read by UI Automation first and a simulated copy that puts every clipboard format back, tray menu (open, look up the clipboard, settings, quit), close keeps the app in the tray, single instance, start at sign-in for unpackaged builds, compact popup (candidates, translations, definitions, pronounce, open in the app, Esc), lookups in the history. Measured in Notepad and Edge: popup content p95 73 to 114 ms with UI Automation, clipboard unchanged after simulated copies, 175 to 188 MB resident ([record](../verification/phase-01-step-5-windows.md)). A-12: a 14-hour resident run with 2,639 lookups, private memory 155 to 170 MB, no hang. Open: other apps of A-11 (Chrome, Word, a PDF viewer, VS Code), elevated windows, two monitors, MSIX `StartupTask`; middle-click waits for spike S2.

## Step 6: Android intake (M)

Share target, `PROCESS_TEXT`, deep links, optional tile, singleTop launch behavior, Android Auto Backup rules.

Exit: A-13.
Status (2026-12-25): `IntakeActivity` (selection menu, share, `quicklookup://lookup` links) and the clipboard tile hand the text to the running app in its own task; the lookup screen shows the entry, records the history and returns to the calling app on Back. Checked on the phone: Chrome's selection menu, cold start, share, links (including a bad language tag), one task ([record](../verification/phase-01-step-6-android.md)). Owner checks: Samsung Notes (PDF) and the tile work; chat apps offer no text share (only Samsung Messages allows selection), so the tile covers them. A-13 met. Auto Backup rules were done in step 4.

## Step 7: Hardening (M)

Performance and memory against [targets](../engineering/performance-requirements.md), accessibility pass, Vietnamese strings review, credits screen and license texts, error states, 8-hour soak, offline pass, permission audit.

Exit: A-10, A-14, A-15 and zero open P0/P1 defects.
Status (2026-12-25): Credits and licenses screen from `dataSources()` with the CC BY-SA 4.0 statement and the required license texts (A-14); accessibility guidelines (labels, 48 dp targets, contrast) pass on the main screens and the popup after four fixes, no overflow at 200 % text; no `INTERNET` permission on Android and no network code (A-10); sizes and memory within the targets; Vietnamese strings reviewed ([record](../verification/phase-01-step-7-hardening.md)). Owner: airplane mode passes (A-10); phone 203 MB PSS, cold start 343 to 452 ms. Open: Play declaration for the asset-delivery foreground service.

## Step 8: Release preparation (M)

Internal tracks first.
1. Android: internal test, then closed test with at least 12 testers for 14 continuous days (Verified requirement); keep a feedback log (needed for the production-access form).
2. Windows: Partner Center submission with the MSIX; WACK clean.
3. Listings, privacy policy page, data safety, content rating, screenshots, icons ([Google Play](../distribution/google-play-readiness.md), [Microsoft Store](../distribution/microsoft-store-readiness.md)).
4. Release pipeline dry run with real packs and signed artifacts ([release process](../engineering/release-process.md)).

Exit: stage 3 of the definition of done (submission). Approval is stage 4.
Status (2026-12-25, part 1): icons from the owner's artwork, MSIX package with the Store identity and a start-at-sign-in task, listing and privacy-policy drafts; owner decisions listed in the [release checklist](../distribution/release-checklist.md).

## Dependencies on owner

Decisions OQ-1 to OQ-4 before Step 1. Play Console and Partner Center accounts and identity verification take calendar time; open them during Step 1, not Step 8.

## Recommended first task after Phase 00

**Spike S3 + S7 on a real Android device, followed by S1 on Windows.** They test the two assumptions that could change the architecture
(Play Asset Delivery with in-place SQLite, and the single-window popup), cost the least, and need no UI.
