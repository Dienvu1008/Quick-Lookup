# Spike S1: Windows popup lookup window

Source of the experiment in [docs/spikes/s1-windows-popup.md](../../docs/spikes/s1-windows-popup.md).
Only files that differ from a fresh Flutter project are kept here.

## Rebuild and run

```powershell
flutter create --platforms=windows --org dev.dienvu --project-name ql_popup_spike popup_spike
# copy this folder's files over the new project (same relative paths), then:
cd popup_spike
flutter build windows --release
$env:QL_PACK_DIR = 'C:\Users\<you>\lkp-data\packs-2026.12.18'   # read-only use
$env:QL_VARIANT = 'warm'                                         # hide | warm | prerender
.\build\windows\x64\runner\Release\ql_popup_spike.exe
```

Select a word in any window and press **Ctrl+Alt+D**. Esc hides the popup. The native log is `%TEMP%\ql_popup_spike.log`.

Automated trials: `.\run_s1.ps1 -Target notepad -Trials 30 -Variant warm -Out result.txt` (output in `%TEMP%`).
The scripts take over the keyboard and mouse while they run and have machine-specific paths.

## Files

| File | Purpose |
|---|---|
| `windows/runner/flutter_window.cpp`, `.h` | Popup window styles, hotkey, selection capture, placement, focus handling, timing channel |
| `lib/main.dart` | Opens the real packs, looks up the captured text, renders the card, reports paint timing |
| `s1_test.ps1` | One automated run against Notepad or Edge |
| `msix/` | Spike S5: manifest, layout and pack script, signing with a test certificate, elevated WACK and install script ([results](../../docs/spikes/s5-msix.md)) |
| `run_s1.ps1`, `run_all.ps1` | Wrappers that restart the app, set the variant and collect logs |
