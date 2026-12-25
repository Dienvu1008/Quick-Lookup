# Phase 01 step 6: Android intake, verification

Date: 2026-12-25. Device: Galaxy Note10+ SM-N975F, Android 12. Build: release bundle with `lang_en` and `lang_vi` in Play Asset Delivery local-testing mode (`tool/device_install_packs.ps1`).

## Design

`IntakeActivity` (no UI, `Theme.NoDisplay`) receives the selection menu (`PROCESS_TEXT`), the share sheet (`SEND` text/plain), `quicklookup://lookup?q=…&lang=…` links and the clipboard tile. It hands the text to `MainActivity` in the app's own task (`ActivityManager.appTasks`, else a new task) and finishes. Dart opens `/lookup`, which shows the entry of the best candidate (other lemmas as chips) and records the lookup in the history with its origin. Back returns to the app the text came from: the caller's package comes from the activity's referrer, and its launch intent brings its task forward.

This replaces the spike's design, in which every selection-menu lookup created a new activity and a new Flutter engine inside the caller's task (spike S6, finding 6).

## Results

| Check | How | Result |
|---|---|---|
| Selection menu in Chrome | Long-press "residential" on en.wikipedia.org/wiki/House, menu ⋮, "Quick Lookup" | Entry "residential" shown; Back returned to Chrome on the same page |
| Selection menu, cold start | `am start` `PROCESS_TEXT` "house" with the app stopped | Entry shown after start; one task |
| Share | `am start` `SEND` "give up" | Phrasal verb entry |
| Link | `quicklookup://lookup?q=nh%C3%A0&lang=vi` | Entry "nhà" |
| Link with a bad language | `lang=bad_tag!` | Language ignored, every installed language tried ("Haus": no entry, German not installed) |
| One task | `dumpsys activity` after several requests | One `MainActivity` task |
| Back without a caller | Request from the shell | Task moved to the back; the next launch shows the search screen |
| Unit and widget tests | `test/features/intake_test.dart` | Untrusted input cleaned (whitespace, 200 characters, unknown origin, long language tag), entry, replace instead of stacking, Back to the caller, empty text, no entry |

The first attempt used `moveTaskToBack` for Back; Android showed the home screen instead of Chrome. Bringing the caller's task forward fixed it.

## Owner checks (A-13), 2026-12-25

| Check | Result |
|---|---|
| Share from messaging apps | **Not offered by the apps.** Only Samsung Messages lets the user select text in a message, and its selection menu reaches Quick Lookup; the other chat apps copy the whole message only. A platform limit, as in spike S6; the tile with the clipboard is the fallback |
| PDF in Samsung Notes | **Works**: the selected word opens in Quick Lookup |
| Quick Settings tile | **Works** |

A-13 is met with the selection menu in Chrome and a PDF reader (Samsung Notes) and share where apps offer it; messaging apps without text selection are covered by the clipboard tile. The store listing must say which paths need the tile (risk R-25).