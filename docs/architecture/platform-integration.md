# Platform integration

Which system-wide lookup features are feasible, restricted or unsuitable, and the spikes that decide the open ones.
Status: Recommendation. **Only the items marked Verified were checked against sources or experiments.** The rest comes from platform
knowledge and must be proved by the named spike before it is promised in a store listing.

## 1. Windows

### 1.1 Approaches compared

| Approach | Reach | Effort | Risk |
|---|---|---|---|
| Flutter only with community plugins (hotkey, tray, window manager) | Good for hotkey and tray; weak for selection capture and mouse hook | Low | Plugin gaps and maintenance |
| **Flutter + small native C++ module in the runner (recommended)** | Everything below | Medium | Native code to maintain; testing needs real windows |
| Separate native helper process (hotkey, hook, tray) + Flutter app | Same, with a small resident footprint | High (IPC, two executables in one MSIX) | Only if the single-process memory budget fails |

### 1.2 Features

| Feature | Mechanism | Feasibility | Notes |
|---|---|---|---|
| Global hotkey | `RegisterHotKey` on a message-only or hidden window | Feasible, reliable, no hook | Pick a default that rarely conflicts (for example `Ctrl+Alt+D`), allow rebinding, report registration failure |
| Floating popup, always on top, no taskbar button | `WS_POPUP` with `WS_EX_TOPMOST` and `WS_EX_TOOLWINDOW` on the Flutter window, kept shown and parked off-screen between lookups | **Verified in spike S1** ([results](../spikes/s1-windows-popup.md)): content p95 175 ms, focus 200/200 | Foreground lock needs a retry with an injected unassigned key |
| Position at cursor, clamp to monitor work area, per-monitor DPI | `GetCursorPos`, `MonitorFromPoint`, `GetDpiForMonitor` | Feasible | Remember size per monitor |
| Get selected text | (1) UI Automation `TextPattern` selection; (2) simulate `Ctrl+C` with `SendInput`, read clipboard, restore previous clipboard; (3) fall back to current clipboard text | (1) works in many native and some browser/Office controls, not all; (2) works nearly everywhere but touches the clipboard; (3) always works. **Verified in step 5** in Notepad and Edge: (1) read every selection in 110 trials; (2) read 20 of 20 and put text, HTML and a bitmap back ([record](../verification/phase-01-step-5-windows.md)) | See privacy below |
| Clipboard lookup | Read clipboard on hotkey | Feasible | No background clipboard monitoring by default |
| Middle-click | Low-level mouse hook (`WH_MOUSE_LL`) | Feasible. **Conflicts:** middle-click opens links in new tabs and starts auto-scroll in browsers. Hooks are scrutinized by security software and add input latency if slow | Opt-in, off by default, modifier required (for example `Ctrl+middle-click`). Spike S2 decides if it ships in Phase 01 |
| Context menu integration | Shell extension | Not recommended: heavy, fragile, needs COM registration, poor fit with MSIX | Deferred |
| Elevated target windows | UIPI blocks input injection and some UIA calls from a non-elevated app into elevated windows | Restricted | Document; do not ask for administrator rights |
| Start at sign-in, tray resident | MSIX `StartupTask` extension or registry run key for non-packaged builds | Feasible; user-controlled | Required for hotkey to work after a reboot |
| PDF, browser, Office, IDE | Depends on selection capture method | Browsers: copy method is most reliable; Adobe Reader and Edge PDF: copy method; VS Code and Office: both work | Test matrix in [testing strategy](../engineering/testing-strategy.md) |

### 1.3 Store packaging constraints (to verify in spike S5)

Desktop apps with a Win32 hotkey, tray and `SendInput` run as full-trust MSIX apps (`runFullTrust`, a restricted capability that Partner Center reviews
and requires a justification for; Microsoft Learn page for capability declarations could not be fetched in this session, so this is **unverified**).
Spike S5 submits a test package to Partner Center (certification only, not published) and runs the Windows App Certification Kit.
Keep a non-Store portable build as a fallback.

### 1.4 Privacy and security

- Simulated copy writes to the system clipboard. Windows clipboard history and cloud clipboard could capture the copied text. Mitigate: restore the previous content immediately, prefer UI Automation first, expose the method choice in settings, and say so in the privacy policy. When Quick Lookup itself writes to the clipboard, use the clipboard formats that exclude content from history and cloud sync (`ExcludeClipboardContentFromMonitorProcessing`).
- The mouse hook never records or stores positions or other events; it reacts only to the configured gesture.
- No network access is needed for these features.

## 2. Android

| Feature | Mechanism | Feasibility | Phase 01 |
|---|---|---|---|
| Share text to Quick Lookup | Activity with `ACTION_SEND`, `text/plain` | Works (spike S6), but chat apps on the test phone offer no system share of message text | Yes, not promoted |
| Selection-menu entry | Activity with `ACTION_PROCESS_TEXT` (exists since API 23; `EXTRA_PROCESS_TEXT`, read-only flag) | **Verified in [spike S6](../spikes/s6-android-intake.md)**: works in Samsung Internet, 263 to 313 ms to the entry, no permission. Not offered by Adobe Reader, which uses its own menu | Yes |
| Deep links | `quicklookup://lookup?q=...&lang=...` custom scheme intent filter | Feasible | Yes (P1) |
| Quick Settings tile | `TileService` opens the app; reads the clipboard only after the app has focus | **Verified in spike S6** on Android 12: clipboard read allowed once the activity has focus, 190 to 229 ms warm. The fallback for apps without the menu entry | P1 (cheap; consider P0 as the PDF fallback) |
| Clipboard lookup | Read the clipboard when the app is in the foreground | Feasible, foreground only; Android 12+ shows a "pasted from clipboard" toast | Yes, on user action only |
| Floating bubble / overlay | `SYSTEM_ALERT_WINDOW` | Restricted: special permission the user grants in settings; Google Play policy lists it as a special permission users must be directed to the system settings page for (Verified wording, Play "Permissions and APIs that Access Sensitive Information") and expects it to be core, disclosed functionality. Also battery and background-service cost | **No** |
| Accessibility service to read screen text | `AccessibilityService` | Unsuitable: heavy Play policy scrutiny, privacy risk, review friction | No |
| Background clipboard watcher | Foreground service | Unsuitable: not permitted for background reads, battery cost | No |
| Floating selection via Android 15+ system features (for example Circle to Search) | n/a | Out of scope | No |

Foreground-only intake plus `PROCESS_TEXT` covers the large majority of "I selected a word in another app" cases without special permissions.

Battery and performance: no background services in Phase 01. The activity starts the Flutter engine on demand; cold start time is a performance target. A launch-mode of `singleTop` with a task affinity reduces repeated cold starts when the user looks up several words in a row.

## 3. Browser integration

Not in Phase 01. Reasons: the Chrome, Edge and Firefox extension stores are three more review processes; the extension needs a bridge to the native app (native messaging) or its own copy of the data (duplicating LKP); and Windows hotkey plus Android share already cover the browser case. Revisit in Phase 04 with the extension talking to the desktop app through native messaging, so data stays in one place.

## 4. Spikes

| ID | Question | Pass criterion |
|---|---|---|
| S1 | Can one Flutter window act as the popup (hidden → visible at cursor, topmost, no taskbar button, focus returned to the previous window)? | Time from hotkey to first painted frame with content ≤ 300 ms p95 on the reference machine; focus returns correctly in 10 of 10 trials in Notepad, Edge, Adobe Reader or equivalent |
| S2 | Does a modifier+middle-click hook work without noticeable input lag or conflicts? | No measurable input delay at 1 kHz mouse, no false triggers in 30 minutes of normal use, works in the target apps |
| S3 | Does the SDK open packs delivered by Play Asset Delivery, on a real device, including after an update? | Packs resolve, verify, open; app update keeps working; free space need documented |
| S4 | Does the SDK open packs inside an installed MSIX, and what are install and update times for 1.46 GB? | Opens read-only; time and disk numbers recorded |
| S5 | Does a full-trust MSIX with tray, hotkey and `SendInput` pass Partner Center certification and WACK? | Certification report clean or issues known |
| S6 | Android: `PROCESS_TEXT`, share target, tile and clipboard behavior on Android 12 and a newer version | Verified on device; clipboard rules recorded |
| S7 | TTS and recorded audio actually play on Android and Windows | Audible on both; failure path tested |
