# Spike S1: one Flutter window as the Windows lookup popup

Date: 2026-12-22. Status: **passed for the tested scope** (Notepad and Edge on one machine). Results are Experimental.
Code: [`experiments/popup-spike`](../../experiments/popup-spike/README.md).

## 1. Question and pass criterion

Can the single Flutter window of the app act as the popup: hidden, shown at the cursor on a global hotkey, topmost, no taskbar button,
showing an entry from the real packs, and returning focus to the previous window? Criterion from [platform integration](../architecture/platform-integration.md#4-spikes):
hotkey to first painted frame with content **≤ 300 ms p95**, focus returned in 10 of 10 trials.

## 2. What was built

- Runner (C++, `flutter_window.cpp`, about 300 lines): window created as `WS_POPUP` with `WS_EX_TOOLWINDOW | WS_EX_TOPMOST` (no taskbar button), `RegisterHotKey` Ctrl+Alt+D, selection capture by simulated Ctrl+C (`SendInput`) with restore of the previous clipboard text, placement at the cursor clamped to the monitor work area and scaled by DPI, hide on Esc (focus returned with `SetForegroundWindow` to the window that was in front) and on focus loss, a method channel `ql/popup` with timing events.
- Dart (`main.dart`): opens all 16 real packs with `openBundledPacks`, tokenizes the captured text, runs `lookupToken`, reads translations into vi and en, and renders a compact card.
- An automated harness (`s1_test.ps1`) that opens a target app, selects a word, presses the hotkey, waits for the "content painted" event, checks foreground and visibility, presses Esc and checks that focus is back.

Timing points: `placed` = the window is moved on screen and asked to take the foreground; `content` = Flutter reports the first frame after the entry is in the widget tree (post-frame callback), measured from `WM_HOTKEY` with `QueryPerformanceCounter`.

## 3. Results

Machine: Windows 11 Pro 23H2, 12 logical processors, NVIDIA Quadro K2100M, one 1536×864 display (scaled). Flutter 3.47.2 release build. Real packs 2026.12.18 (16 packs).

| Run | Trials | Capture ok | Popup focused | Focus returned after Esc | Hidden after Esc | Content p50 / p95 / max (ms) |
|---|---|---|---|---|---|---|
| Notepad, hide/show variant | 30 | 30 | 30 | 30 | 30 | 73.9 / 164.5 / 241.2 |
| Notepad, warm variant | 30 | 30 | 30 | 30 | 30 | 67.4 / 81.3 / 244.3 |
| Notepad, prerender variant | 30 | 30 | 26 | 30 | 26 | 56.0 / 62.5 / 242.4 |
| Notepad, warm, final build, **200 trials** | 200 | 200 | 200 | 200 | 200 | 68.6 / 174.7 / 378.9 |
| Edge, warm, final build | 60 | 59 | 60 | 60 | 60 | 71.6 / 162.6 / 374.9 |

Variants: *hide* uses `SW_HIDE` and `SW_SHOW`; *warm* keeps the window shown but parked off-screen and moves it on; *prerender* moves it on only after the content frame. **Warm is recommended**: same reliability as hide, lower p95. Prerender lost focus in 4 of 30 trials and was rejected.

Other measurements:

| Item | Value |
|---|---|
| Selection capture (simulated copy, until the clipboard changes) | about 40 to 50 ms in Notepad and Edge; the clipboard wait is the main cost |
| SDK open | first run 31.3 s (SHA-256 of 2.94 GB), later 1.25 to 1.32 s |
| Memory with 16 packs open | 110 to 143 MB working set at start; 130 to 160 MB after 200 lookups. Target P-08 (≤ 250 MB) met |
| Memory growth over 200 lookups | +5 to +30 MB between runs; not a leak test (an 8-hour soak is still open) |
| Idle CPU over 60 s | 0 % (P-11 met) |
| Handles and threads | 348 to 355 handles, 21 to 30 threads, stable |

## 4. Problems found and fixed during the spike

| Problem | Cause | Fix kept in the code |
|---|---|---|
| No text captured at first (0 of 30) | The test harness sent keys without scan codes, so Notepad ignored its own selection keys. Not a product bug | Harness uses `MapVirtualKey` scan codes |
| Alt key could open the target app's menu after the hotkey | `RegisterHotKey` swallows "D", so the target app sees Alt down and Alt up alone | Send an unassigned key (0xE8) before releasing Alt |
| About 5 % of trials: Windows refused `SetForegroundWindow` (foreground lock) | Foreground-lock rules: the process must own the last input event | Retry up to 4 times, injecting an unassigned key (0xE8) before each retry. Final runs: 200 of 200 and 60 of 60; 4 of 200 needed one retry |
| `AttachThreadInput` to the foreground thread | Tried for the focus problem | Rejected: the popup lost focus right after detaching and hid itself, and latency doubled |

## 5. Findings that change the product design

1. **The single-window design works.** The helper-process fallback (ADR 0003 option D) is not needed for latency, focus or memory. Revisit only if the 8-hour soak or more apps fail.
2. **Clipboard data loss risk.** The capture restores the previous clipboard only when it held text. If the user had copied an image or a file, simulated copy replaces it. The product must either read selection through UI Automation first, or save and restore all clipboard formats, or warn. This is a P0 privacy and data-preservation requirement.
3. **Copied text enters Windows clipboard history.** Same finding as in the privacy document; still to be mitigated.
4. **Edge sometimes needs longer than 300 ms to put the selection on the clipboard** (1 of 60 plus the first trial of a session). Use a longer timeout (500 ms), and fall back to the current clipboard text with a visible "from clipboard" label.
5. **Alt+F4 on the popup must hide, not quit**, and the popup must hide on focus loss. Both are implemented in the spike.
6. The first trial in a session is slower (240 to 420 ms) because of a cold lookup. Warming the SDK with one silent lookup after start would remove it.

## 6. Not tested

| Gap | Why it matters | Next step |
|---|---|---|
| Chrome, Firefox, Word, Acrobat, VS Code, terminals, Electron apps | Only Notepad and Edge are installed on this machine | Run the harness on a machine with them, or install the free ones |
| Elevated target windows | UIPI blocks `SendInput` into them | Expected to fail; verify the fallback message |
| Multiple monitors, mixed DPI, DPI change while hidden | Placement and scaling | Test on a two-monitor setup |
| 8-hour soak with sleep and resume | Memory growth, hotkey survival after sleep and session lock | Overnight run |
| Hotkey conflict | Another app owning Ctrl+Alt+D | Registration failure path is logged; needs UI |
| Real human use | The harness types much faster than a person and never moves the mouse | Owner hands-on check |
| Screen readers | Popup must announce its content | Accessibility pass |
| Store packaging (MSIX, full trust) | `SendInput` and the hotkey inside a packaged app | Spike S5 |
