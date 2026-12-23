# Spike S6: Android intake

Source of the experiment in [docs/spikes/s6-android-intake.md](../../docs/spikes/s6-android-intake.md).
Only files that differ from a fresh Flutter project are kept here. No packs are committed.

## Rebuild

```powershell
flutter create --platforms=android --org dev.dienvu --project-name ql_intake_spike intake_spike
# copy this folder's files over the new project (same relative paths), then:
.\build_install.ps1     # release APK (arm64), install, push en/vi/de/zh core packs + trimmed catalog
.\intent_tests.ps1      # cold and warm intents through adb; log in %TEMP%\s6_tests.txt
```

Both scripts have the device address and machine paths hard-coded.

| File | Purpose |
|---|---|
| `android/app/src/main/AndroidManifest.xml` | Intent filters for `SEND`, `PROCESS_TEXT` and `quicklookup://lookup`; the tile service |
| `.../MainActivity.kt` | Converts intents into lookup requests on the `ql/intake` channel; reads the clipboard after a tile tap once the window has focus |
| `.../LookupTileService.kt` | Quick Settings tile that opens the activity (`startActivityAndCollapse`) |
| `lib/main.dart` | Opens the packs from the app's external files directory, looks up the text, logs intent-to-paint time |
