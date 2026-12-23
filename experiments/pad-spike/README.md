# Spike S3 and S7: Play Asset Delivery and pronunciation audio

Source of the experiment described in [docs/spikes/s3-s7-android.md](../../docs/spikes/s3-s7-android.md).
This folder holds only the files that differ from a fresh Flutter project. The dictionary packs are not committed.

## Rebuild

```powershell
flutter create --platforms=android --org dev.dienvu --project-name ql_pad_spike pad_spike
# copy this folder's files over the new project (same relative paths), then:
cd pad_spike
..\prepare_packs.ps1 -PackDir C:\Users\<you>\lkp-data\packs-2026.12.18 -Project .
flutter build appbundle --release
# simulate Play Asset Delivery on a connected device (bundletool 1.18.3):
java -jar bundletool.jar build-apks --bundle=build\app\outputs\bundle\release\app-release.aab `
  --output=build\spike.apks --local-testing --connected-device `
  --ks=$env:USERPROFILE\.android\debug.keystore --ks-pass=pass:android `
  --ks-key-alias=androiddebugkey --key-pass=pass:android
java -jar bundletool.jar install-apks --apks=build\spike.apks
adb logcat -s flutter | findstr SPIKE
```

`tool_rebuild.ps1` is the author's convenience script and has machine-specific paths.

## Files

| File | Purpose |
|---|---|
| `lib/main.dart` | Runs the whole sequence on launch and logs lines starting with `SPIKE:` |
| `android/app/src/main/kotlin/.../MainActivity.kt` | Method channel `ql/pad`: `locations`, `fetch`, `states`, `remove` over the Play asset-pack manager |
| `android/vi_pack`, `android/vi_audio_pack` | Fast-follow and on-demand asset-pack modules |
| `android/app/proguard-rules.pro` | R8 keep rules that stop the release crash caused by the WorkManager database |
| `prepare_packs.ps1` | Copies the vi packs (read-only on the source) and writes the trimmed catalog |
