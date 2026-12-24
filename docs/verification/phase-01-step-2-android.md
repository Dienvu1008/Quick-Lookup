# Phase 01 step 2: dataset delivery on a real Android phone

Date: 2026-12-24. Device: Galaxy Note10+ SM-N975F, Android 12, wireless debugging.
Install method: `tool/device_install_packs.ps1` (bundletool 1.18.3 local-testing mode). This simulates Play Asset Delivery on the device; **it is not the Play Store**.
Input on the phone was sent only after checking that Quick Lookup had the focus.

## Builds

| Build | Asset packs | Bundle | Build time |
|---|---|---|---|
| A | lang_en, lang_vi, lang_zh, audio_vi (1.64 GB) | 744 MB | 1,410 s |
| B, C, D | lang_vi, audio_vi, lang_zh (about 720 MB) | 368 MB | 282 to 494 s |

Build time grows with the packs included; daily development uses small sets. A full 2.94 GB bundle is a release-only build.

## Results

| # | Check | Result |
|---|---|---|
| 1 | Packs open in place from the asset-pack folders through the linked view | Pass. Build A: English 3 packs. Build B: Vietnamese 3 packs, then 4 with recordings, then 7 with Chinese |
| 2 | First start requests missing fast-follow packs | Pass (build B, fresh install): `startDownload([lang_vi])` at start; `lang_en`, not in the build, is skipped; the dictionary reopened by itself about 6 s later with 3 packs |
| 3 | Pack states shown per language | Pass after fix F1: Installed, Not installed, Not included in this build |
| 4 | On-demand recordings for Vietnamese | Pass: 3 to 4 packs, "nhà" then played the recording |
| 5 | On-demand Chinese | Pass after fix F2: only `lang_zh` requested; 7 packs, languages vi, zh, without restarting |
| 6 | Remove Chinese | Pass after fix F3: back to 4 packs without restarting |
| 7 | App update over an installed version | Pass (builds C and D installed over B): downloaded packs kept, dictionary opened at once |
| 8 | Device voice through the SDK | Pass (build A): "house" without a recording played the device voice |
| 9 | Missing voice | Pass: "你好" reported "No voice for this language is installed" (no Chinese voice on this phone, spike S7) |
| 10 | Repair of a damaged pack | Not run on the device: delivered files are in app-private storage and the release build is not debuggable. Covered by the widget test with a damaged pack |
| 11 | Offline | Not run: turning off the network also ends wireless debugging. Local-testing delivery uses no network |

## Defects found on the device and fixed

| ID | Defect | Cause | Fix |
|---|---|---|---|
| F1 | Every language showed "Status unknown" | `getPackStates` fails for the whole list when one name is not in the build | One request per pack in Kotlin; such packs get status -1 (`notInBuild`) |
| F2 | Installing Chinese failed with an unhandled `PlatformException` ("No APKs available for pack 'lang_en'") | The rule added `lang_en` although the build has no such pack; errors were not caught | Packs not in the build are never requested; install, remove and repair errors show "The download could not start" |
| F3 | After Remove the screen still said Installed and the dictionary kept the removed language until restart | Play sends no state event when a pack is removed | The app announces the change itself after `remove`, which re-reads states and reopens the dictionary |

## Still open

- Real Play delivery (internal test track): download over cellular, `WAITING_FOR_WIFI` and the user-confirmation dialog (`needsConfirmation` is shown but no dialog is offered yet), Play patching packs on app updates.
- Full 2.94 GB on a phone: storage, first verification time (LKP measured 45 s).
- Extra permissions added by the asset-delivery library (risk R-22).
