# Spike S6: Android intake (selection menu, share, deep link, Quick Settings tile, clipboard)

Date: 2026-12-23. Status: **passed**, with two platform limits (PDF readers, chat apps) and two product findings.
Code: [`experiments/intake-spike`](../../experiments/intake-spike/README.md).

## 1. Setup

| Item | Value |
|---|---|
| Device | Galaxy Note10+ SM-N975F, Android 12 (API 31), wireless debugging |
| App | Release APK (arm64) built with Flutter 3.47.2, `lexicon_sdk` `sdk-v0.9.0` |
| Data | The four real core packs (en, vi, de, zh; 1.05 GB) and a catalog listing only them, pushed to the app's external files directory (58 s over Wi-Fi) |
| Manifest | One activity (`singleTop`) with filters for `SEND` text/plain, `PROCESS_TEXT` text/plain and `quicklookup://lookup`; a `TileService`. **No permissions requested** (only the system's `BIND_QUICK_SETTINGS_TILE` guard on the service) |

## 2. Automated results (intents sent with `adb shell am start -W`, no touch input)

| Path | Registered with the system | Result |
|---|---|---|
| Share (`ACTION_SEND`) | Listed for text/plain | "give up" found as a phrasal verb |
| Selection menu (`ACTION_PROCESS_TEXT`) | Listed. 17 apps on this phone handle it, including Samsung's dictionary, dict.cc, Google Translate, ChatGPT, Claude and Copilot | Text and the read-only flag received |
| Deep link (`quicklookup://lookup?q=…&lang=…`) | Resolves directly to the activity | "nhà", "学习" (percent-encoded), "Haus" with `lang=de` found |

| Timing | Value |
|---|---|
| Cold start, Android first frame (`TotalTime`) | 465 to 543 ms over 8 cases |
| Cold start, `onCreate` to entry painted | 264 to 357 ms |
| Warm (activity on top), `onNewIntent` to entry painted | 11 to 160 ms, median 89 ms (n = 17) |
| SDK open, first time (SHA-256 of 1.05 GB) / later | 8.25 s / about 200 ms |
| Memory | 118 MB PSS |

Edge cases: empty text and a missing extra showed "nothing to look up". A 10,800-character share was capped to 200 characters before lookup and did not stall.
Targets P-05 (warm ≤ 500 ms, cold ≤ 2 s) and P-10 (≤ 300 MB PSS) are met.

## 3. Owner hands-on results

| Check | Result |
|---|---|
| Selection menu in the browser (Samsung Internet, `com.sec.android.app.sbrowser`) | **Works.** 6 lookups ("strikes", "including", "ballistic", "infrastructure", "injured", "artillery"), 263 to 313 ms from `onCreate` to the painted entry. The read-only flag was set |
| Share from chat apps | **Not possible.** The chat apps on the phone offer only internal forwarding or built-in AI translation, no system share of message text. Not a bug in our app |
| Quick Settings tile + clipboard | **Works.** Android allowed the clipboard read once the activity had focus (`hasClip=true`); 190 to 229 ms when the app was running, 889 ms when the activity had to be created |
| Adobe Acrobat Reader (PDF) | **No "Look up" entry.** The log shows no `PROCESS_TEXT` intent from Adobe: the reader uses its own selection menu and does not list other apps' text actions. Workaround: Copy in Adobe, then the tile |

## 4. Findings

1. **The selection menu is the main Android entry point**, and it needs no permission. It works in browsers. It does not appear in apps that draw their own selection menu (Adobe Reader here). The supported-apps statement in the store listing must say so.
2. **Clipboard through the tile is the fallback** for apps without the menu entry. It follows the Android 10+ rule (read only with focus) and needs no permission. It is cheap to keep: the tile service runs only while the Quick Settings panel is open.
3. **Share is low value for chat apps** on this phone, but remains useful from browsers and notes apps. It costs one intent filter. Keep it, but do not promote it.
4. **Language guessing from characters does not work.** "Haus" (no umlaut) was guessed as English, "anmeckert" as English, and a Vietnamese word with "ế" was missed because the spike's character list was incomplete. The product needs a source-language setting, with "try all installed languages" as the default, and shows the languages that produced matches. This also affects the Windows popup.
5. **Deep-link parameters are untrusted input.** `lang=bad_tag!` raised an unhandled Dart exception (`LanguageCode()` throws), so the screen did not update. The product must use `LanguageCode.parse`, cap the length of `q`, and show an error state.
6. **Each selection-menu lookup created a new activity instance** (a fresh Flutter view, about 300 ms), even with the process alive, because the intent arrives in the caller's task. Options to test in Phase 01: a cached `FlutterEngine` shared by instances, or a lightweight translucent lookup activity. Not a blocker at about 0.3 s.
7. The menu is crowded on Samsung phones (17 handlers). The menu label must be short and recognizable ("Quick Lookup").
8. `adb shell am` corrupted non-ASCII extras on this Windows host. Tests must pass non-ASCII text through percent-encoded deep links or from inside the device.

## 5. Not tested

Chrome itself (only Samsung Internet was used; the earlier automated query lists the app for the system's text actions), Google Docs, other PDF readers, Gboard and Samsung Keyboard clipboard suggestions, Android 13 to 16 behavior (clipboard toast, `startActivityAndCollapse` with a `PendingIntent` on API 34+ is coded but not run), and a low-RAM device.
