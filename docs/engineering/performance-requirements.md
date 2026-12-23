# Performance requirements

Targets for Phase 01. **Provisional targets are marked and must be calibrated by the spikes** (S1, S3, S4) before they become acceptance gates.
Inputs are measurements already taken: LKP's device benchmark (Galaxy Note10+) and this project's desktop probe.

## 1. Baselines measured so far

| Source | Measurement |
|---|---|
| LKP device benchmark, Galaxy Note10+, release APK, 16 packs | Scoped search p95 10.7 to 71.6 ms; autocomplete p95 under 4 ms; lookup p95 12.1 to 51.9 ms (German 51.9 ms missed the 50 ms target) |
| LKP shipping document | First start per app version: 28 s desktop (4 isolates), 45 s on the phone. Later starts 1.1 to 1.4 s on the phone, 1.2 s on desktop |
| Probe, Windows desktop, warm | Search p50 45 ms, p95 210 ms, max 328 ms (unscoped queries dominate). Autocomplete 4 to 32 ms. Second open 2.8 s |
| Probe, cold queries | 314 ms (`run`, en), 424 ms (`Haus`, de), 636 ms (`house`, unscoped) right after opening |
| Probe, empty Flutter app on Windows | 154 MB working set 6 s after launch (no packs opened) |
| Probe builds | APK 46.0 MB universal (3 ABIs), Windows build folder: `flutter_windows.dll` 21 MB, `sqlite3.dll` 1.7 MB |

## 2. Targets

| ID | Metric | Target | Status |
|---|---|---|---|
| P-01 | Scoped search, keystroke to results, warm | p95 ≤ 100 ms on both reference devices | From LKP target; verified on phone and desktop |
| P-02 | Unscoped search | p95 ≤ 250 ms, results labeled by language, debounced 120 ms, never blocks typing | Provisional: probe p95 was 210 ms |
| P-03 | Token lookup (`lookupToken`) | p95 ≤ 50 ms | From LKP target; German currently at the edge |
| P-04 | Windows hotkey to painted popup with content, app already resident | p95 ≤ 300 ms (includes selection capture) | Met in spike S1: p95 175 ms (Notepad, 200 trials), 163 ms (Edge, 60 trials) |
| P-05 | Android share to entry visible, warm process | p95 ≤ 500 ms; cold process ≤ 2 s | Met in spike S6: warm 11 to 160 ms; cold first frame 465 to 543 ms and entry about 0.3 s after `onCreate` |
| P-06 | Start after first-run preparation | Interactive within 3 s | Probe: 2.8 s on desktop; phone 1.1 to 1.4 s (LKP) |
| P-07 | First-run preparation | Progress shown; ≤ 60 s on the reference phone for the packs installed; never blocks the user from leaving | LKP: 45 s phone for all 16 packs. Smaller installs shorter |
| P-08 | Windows resident idle memory (tray, popup hidden, packs open) | ≤ 250 MB working set | Met in spike S1: 110 to 160 MB with 16 packs open |
| P-09 | Windows memory after 8 h and 500 lookups | Growth ≤ 30 MB from the first hour | Provisional |
| P-10 | Android memory during use | ≤ 300 MB PSS | Spike S6: 118 MB PSS with 4 core packs |
| P-11 | Windows idle CPU | ≤ 0.5 % average, no wake-ups when idle except OS messages | Spike S1: 0 % over 60 s |
| P-12 | Android background cost | No services, no wake locks, no network, no alarms | Absolute |
| P-13 | Download size without packs | Android base ≤ 40 MB; MSIX code ≤ 60 MB | Provisional (universal APK was 46 MB before ABI splitting) |
| P-14 | Disk after install | At most the sum of installed pack files plus 50 MB | Absolute |

## 3. Measurement method

- **Latency:** warm-up pass, then at least 5 rounds of the golden query list; report p50, p95, max; same method as LKP's benchmark so numbers are comparable. Record device, OS, app build, SDK tag and dataset release with every result.
- **Popup:** a native timestamp at `WM_HOTKEY` and a Dart timestamp at first frame with content; difference is P-04. Measure with the Flutter timeline and ETW if needed.
- **Memory:** Windows `GetProcessMemoryInfo` sampled every 30 s for 8 h; Android `dumpsys meminfo` and the Android Studio profiler.
- **CI use:** noisy shared runners are used only for regression trends (ratio against a baseline from the same runner type). Absolute targets are checked on reference hardware at release, by a script that writes `docs/perf/<release>.md`.

## 4. Mitigations if targets fail

Scope searches by default; cap results (20); debounce; keep the SDK on a background isolate if the main isolate stalls (the SDK is Dart and isolate-friendly; verify); reduce the SQLite page cache; lazy-load audio and media; split language packs; move the Windows resident part to a native helper process ([ADR 0003](../decisions/adr-0003-application-architecture.md), option D).
