# SDK consumer probe

Phase 00 experiment. It shows that an external Flutter project can depend on
`lexicon_sdk` through a git dependency on tag `sdk-v0.9.0`, and exercises the SDK
against the real 2026.12.18 packs. It is evidence, not the product.

Results and conclusions: [docs/architecture/sdk-integration.md](../../docs/architecture/sdk-integration.md).

## Files

| File | Purpose |
|---|---|
| `pubspec.yaml` | The git dependency under test, plus `flutter_tts`. |
| `bin/probe.dart` | Opens the real packs with `openBundledPacks`, then runs search, autocomplete, tokenize and contextual lookup, saved vocabulary, collections, history, backup, knowledge reads and credits. |
| `bin/probe2.dart` | Re-opens with the verification state cached, measures warm search latency, and inspects translations. |
| `lib/main.dart` | Minimal Flutter app with a `NativeOsTtsProvider` over `flutter_tts`. Exists to prove the Android and Windows builds. |

The `android/` and `windows/` runner folders are not committed. Recreate them with
`flutter create --platforms=android,windows --org dev.dienvu --project-name ql_probe .`.

## Running

```powershell
cd experiments/sdk-consumer-probe
flutter pub get
dart analyze --fatal-infos

# Reads the real packs (read-only). The second argument is a scratch directory
# for the user database and the verification state.
dart run bin/probe.dart  C:\Users\<you>\lkp-data\packs-2026.12.18 $env:TEMP\ql_probe_work
dart run bin/probe2.dart C:\Users\<you>\lkp-data\packs-2026.12.18 $env:TEMP\ql_probe_work
```

The first run reads every pack once to verify SHA-256 (about 28 s on the test machine).

## Windows build notes

- `flutter_tts` needs `nuget.exe` on `PATH` for `flutter build windows`.
- Build outside `%TEMP%`. Under `%TEMP%` MSBuild warns MSB8029 and the build failed with
  `Permission denied` on an `.obj` file.
- Do not copy a project folder that already holds `windows/flutter/ephemeral`; recreating the
  plugin symlinks then fails with errno 183.
