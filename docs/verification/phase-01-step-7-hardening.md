# Phase 01 step 7: hardening, verification

Date: 2026-12-25. Builds: Windows release and the Android release bundle of step 6 (`lang_en`, `lang_vi`).

## A-14: credits

The Credits and licenses screen (Dictionary status, "Credits and licenses") is built only from the SDK's `dataSources()`: every source with its version, credit, license, license link, home page and packs, grouped by use (dictionary, word selection, recordings, pictures, emoji names). It shows the CC BY-SA 4.0 statement for the dictionary packs and the app's own Apache-2.0 notice. "License texts and open-source software" opens Flutter's license page, to which the texts that must ship in full (`requiredLicenseTexts` of the SDK: Noto Emoji, Unicode) are added for the installed packs. Widget test: `test/features/credits_a11y_test.dart`.

## A-15: performance, size, memory, accessibility

| Target | Value | Source |
|---|---|---|
| P-01 scoped search p95 ≤ 100 ms | Desktop warm 30 to 75 ms per query; phone p95 en 57 ms, de 72 ms | Step 3 probe; LKP release-readiness 6.4 on the same phone |
| P-03 token lookup p95 ≤ 50 ms | Desktop warm 30 to 75 ms for "run" (5 candidates, 112 senses), 30 ms "house"; German 51.9 ms on the phone (accepted by the owner, LKP open gap 6) | Step 5 probe; LKP |
| P-04 Windows popup ≤ 300 ms p95 | 73 to 114 ms | Step 5 record |
| P-05 Android intake warm ≤ 500 ms, cold ≤ 2 s | warm about 90 ms, cold about 0.3 s after `onCreate` | Spike S6; step 6 kept one task, so warm requests no longer start a Flutter engine |
| P-08 Windows resident ≤ 250 MB | 175 to 188 MB working set | Step 5 |
| P-09 growth after 8 h ≤ 30 MB | 3 MB private (14 h, 2,639 lookups) | Step 5 soak |
| P-10 Android ≤ 300 MB PSS | 203 MB after six lookups (en and vi packs, `dumpsys meminfo`, 2026-12-25) | Phone |
| A-01 second start ≤ 3 s | Android cold start to the first frame 343 to 452 ms over 5 starts (`am start -W`) | Phone |
| P-11 Windows idle CPU ≤ 0.5 % | 66 s CPU in 8 h 15 min with a lookup every 20 s | Step 5 soak |
| P-13 Android base ≤ 40 MB | 23 MB (arm64 split 21.9 MB + master 1.1 MB) | Bundletool output |
| P-13 MSIX code ≤ 60 MB | 32.5 MB (release folder without packs) | Windows build |

Accessibility, checked with Flutter's guidelines (`meetsGuideline`) on the search screen, the results, the entry and the Windows popup: every tappable element has a label, is at least 48 × 48 dp, and text meets the contrast ratio. Two defects were fixed: the search box's clear button and the add-tag button had no label; the save and tap-to-lookup buttons were 40 dp (compact density). The main screens show no overflow at 200 % text size.

## A-10: offline

The Android app has **no `INTERNET` permission** (`aapt2 dump permissions`), so it cannot reach the network; the Windows app has no network code (`lib/` uses no HTTP or sockets). Dictionary, search, lookup, pronunciation from packs, saved words, history and backup files are all local. Pack downloads go through Google Play, not the app. **The owner ran the app in airplane mode on 2026-12-25: everything worked** (A-10 met).

## Permission audit (Android)

| Permission | From | Note |
|---|---|---|
| `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `WAKE_LOCK`, `ACCESS_NETWORK_STATE`, `RECEIVE_BOOT_COMPLETED` | Play Asset Delivery (WorkManager), risk R-22 | With target SDK 36, a data-sync foreground service needs a declaration in Play Console. Removing them needs a real Play delivery test first |
| `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | AndroidX, app-private | Not shown to users |

No camera, microphone, location, contacts, storage or overlay permission. The tile service is guarded by the system permission `BIND_QUICK_SETTINGS_TILE`.

## Vietnamese strings

All 145 strings exist in Vietnamese. Reviewed for consistency: "khay hệ thống" is now used everywhere for the Windows notification area, "Sửa lỗi" for Repair, and three sentences were reworded (delete confirmation, unavailable saved word, accessibility-only capture). The Windows repair path keeps Windows' own labels ("Tùy chọn nâng cao").

## Open

- Play Console declaration for the data-sync foreground service, or removal of the WorkManager permissions after a real Play delivery test (step 8).
- Screen readers (TalkBack, Narrator) by hand: not planned by the owner for Phase 01; the guideline tests cover labels.
