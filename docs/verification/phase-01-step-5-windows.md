# Phase 01 step 5: Windows system-wide lookup, verification

Date: 2026-12-24. Machine: the development PC of [spike S1](../spikes/s1-windows-popup.md) (Windows 11, one 1536×864 display, scaled). Release build with the 16 packs of Dataset_Release 2026.12.18, started with `--background` (resident in the tray). Harness: [`tool/windows_popup_test.ps1`](../../tool/windows_popup_test.ps1), which selects a word in the target app, presses Ctrl+Alt+D, waits for the popup's content frame, presses Esc and checks the focus. It sends keys only while the target or the popup is in front.

"Content" is the time from the hotkey to the frame that shows the headword, from the runner's and Dart's clocks (`QL_DESKTOP_LOG` timing log). The runner logs no selected text, only its length and source.

## Results

| Run | Trials | Read by | Text read | Popup focused | Focus back after Esc | Content p50 / p95 / max (ms) |
|---|---|---|---|---|---|---|
| Notepad, automatic, fresh start with warm-up | 30 | UI Automation 30 | 30 | 30 | 30 | 59 / 114 / 145 |
| Notepad, automatic, warm | 50 | UI Automation 50 | 50 | 50 | 50 | 47 / 73 / 121 |
| Edge, automatic, cold (before the warm-up existed) | 20 | UI Automation 20 | see note | 20 | 20 | 76 / 652 / 1554 |
| Edge, automatic, second round | 10 | UI Automation 10 | see note | 10 | 10 | all ≤ 113 |
| Notepad, copy only | 20 | Simulated copy 20 | 20 | 20 | 20 | 158 / 457 / 495 |

Target P-04 (≤ 300 ms p95, resident) is met with UI Automation in Notepad and Edge. The copy path costs about 80 ms more (the target app's clipboard write).

Note on Edge: the harness selects a line by clicking at a computed position; 8 of 20 clicks landed on a neighbouring line, so the captured length differed from the planned word. Every popup showed the text that was selected.

Clipboard (risk R-24), checked by comparing the clipboard's formats and a hash of its text before and after a run:

| Clipboard before the run | Method | Result |
|---|---|---|
| Text only | Copy only, 10 trials | Same formats, same text |
| Text, HTML and a 40×30 bitmap | Copy only, 6 trials | Same formats, same text, the bitmap intact (size and pixel colour) |
| Text, HTML and the bitmap | Automatic in Edge, 20 trials | Unchanged (UI Automation never touched it) |

Memory (P-08, ≤ 250 MB resident): 175 to 188 MB working set, 153 to 162 MB private, about 720 handles, after 30 to 60 lookups.

## Defects found and fixed during the step

| Defect | Cause | Fix |
|---|---|---|
| Ctrl+Alt+D could not be registered | The MSIX package of spike S5 was still running and held the hotkey | Stopped it; the app reports "in use" in Settings |
| Every second simulated copy failed and took 1.2 s | After a restore our window owned the clipboard; the next copy made Windows send it `WM_DESTROYCLIPBOARD` and wait, while the window thread was waiting for that copy | A clipboard-owner window on its own thread |
| The saved clipboard was not put back | The app that had just copied (Notepad, Edge) kept the clipboard open longer than the 100 ms retry | Open retried up to 2 s for the restore; wait until the clipboard is quiet before reading |
| An empty marker format was dropped | Formats present without data were skipped | Kept, empty |
| Popup content up to 400 ms late | Moving the window with a frame or size change makes the window thread wait for a Flutter frame of that size | Only the position changes from the resident window |
| Content frame held back by the entry load | The SDK's SQLite reads run on the Dart isolate, which shares the window thread | Paint the headword first, then load the entry (risk R-29, LKP proposal L12) |
| First lookup after start 0.6 to 1.5 s | Cold pages and lazy setup | One silent lookup per language when the dictionary opens |
| Settings file write failed now and then | Two saves shared the temporary file; a reader held the old file | Saves queued per file; replace retried |

## Not tested yet

| Gap | Why it matters | Next step |
|---|---|---|
| Chrome, Word, Acrobat or another PDF viewer, VS Code (A-11) | Only Notepad and Edge are installed here | Owner hands-on check, or a machine with them |
| Elevated target windows | UIPI blocks reading; the popup says so and shows the clipboard | Check with an administrator Notepad |
| Two monitors, mixed DPI | Placement uses the cursor's monitor | Owner check |
| Start at sign-in in the MSIX build | The Run value does not apply to packaged apps; a `StartupTask` in the manifest is needed | Release packaging (step 8) |
| Middle-click lookup | Optional and decided by spike S2, which has not run | Later |
| Real human use | The harness is faster than a person and never moves the mouse during a lookup | Owner check |

## Soak

Started 2026-12-24 18:13 with `QL_SOAK_SECONDS=20` (a lookup every 20 s in the off-screen window, no history) and stopped 2026-12-25 09:00, after 14 h 40 min and 2,639 lookups. Process samples every 5 minutes for the first 8 h 20 min (100 samples):

| Measure | First hour | Whole run |
|---|---|---|
| Private memory | 155 to 167 MB | 155 to 170 MB |
| Handles | 683 to 686 | 683 to 686 |
| Threads | 24 to 30 | 24 to 30 |
| Responding | always | always |
| CPU time | | 66 s in 8 h 15 min |

The Dart log (every 10 minutes) continued to the end without a gap; resident memory reported by Dart stayed between 75 and 209 MB (Windows trims the working set when idle). **A-12 is met on this machine**: no crash or hang, private memory growth 3 MB after the first hour (P-09 allows 30 MB). Sleep and resume, session lock and the hotkey after them were not part of this run.
