# Spikes S3 and S7: Play Asset Delivery with SQLite packs, and pronunciation audio on Android

Date: 2026-12-22. Status: **S7 complete for Android; S3 complete in local-testing mode, real Play delivery pending.** What ran is Experimental; what could not be tested is listed in section 5.
Code: [`experiments/pad-spike`](../../experiments/pad-spike/README.md).

## 1. Setup

| Item | Value |
|---|---|
| Device | Galaxy Note10+ SM-N975F, Android 12 (API 31), arm64-v8a, connected over wireless debugging. Free storage on `/data` was 8.2 GB of 229 GB (97 % used) |
| Toolchain | Flutter 3.47.2, AGP 9.1.0 (built-in Kotlin), Gradle 9.3.1, `com.google.android.play:asset-delivery:2.3.0`, bundletool 1.18.3 |
| SDK | `lexicon_sdk` git dependency on `sdk-v0.9.0` (same as the probe) |
| Data | Real Vietnamese packs of release 2026.12.18, copied unchanged from `lkp-data` into two asset packs: `vi_pack` (fast-follow: vi-core, vi-ext, vi-media, 270,832,231 bytes) and `vi_audio_pack` (on-demand: vi-audio, 14,463,351 bytes). A trimmed `catalog.json` (the four vi entries, unchanged otherwise) ships in `vi_pack` |
| Install method | `flutter build appbundle --release`, then `bundletool build-apks --local-testing` and `install-apks`. This simulates Play Asset Delivery on the device. **It is not the Play Store** |

## 2. Results, S3 (asset delivery with in-place SQLite)

| # | Question | Result |
|---|---|---|
| 1 | Does Gradle accept the packs? | Yes. Release AAB 170.0 MB (the 285 MB of packs compress to about 160 MB inside the bundle). 267 s build |
| 2 | Does the app start with the library? | **No at first.** The release build crashed at launch: R8 removed the Room-generated `WorkDatabase_Impl` that `androidx.work` (a dependency of `asset-delivery`) needs. Fixed with keep rules in `proguard-rules.pro`. **Any release build using Play Asset Delivery needs these rules.** A debug build would not have shown it |
| 3 | Is the fast-follow pack present at first launch? | **No in local-testing mode.** `getPackLocation` returned null and the state was `NOT_INSTALLED` (8). The app must call `fetch` and wait. Real Play is documented to start fast-follow downloads right after install (Verified, developer.android.com), but the app cannot assume it has finished. The same code path serves on-demand packs |
| 4 | Where do the files live? | `/data/data/<package>/files/assetpacks/<pack>/<version>/<version>/assets`, in app-internal storage. One copy only (no duplication into another folder) |
| 5 | Can the SDK open them in place? | **Yes.** `openBundledPacks` works on a directory of **symlinks** created in app storage that point to the files of the several asset-pack folders, plus the `catalog.json`. This removes the multi-folder problem (LKP task L2) without copying data. SQLite opened the files through the links |
| 6 | Timing | First open of the three fast-follow packs (about 260 MB, includes SHA-256 verification): **2,424 ms**. Re-open with verification state cached: 265 ms, 193 ms, 450 ms. Extrapolated to 2.9 GB this is consistent with LKP's 45 s figure for the phone |
| 7 | Missing pack handling | With the audio pack not yet fetched, `packProblems` listed `vi-audio:missing`, and vi-core, vi-ext, vi-media worked, search worked. After `fetch` of the on-demand pack and a re-open: 4 packs, no problems. Search "nhà" returned results both times |
| 8 | Fetching an on-demand pack | Completed in 173 ms (local testing, no network). Real download timing is not measured |
| 9 | Survives an app reinstall over itself | Yes (packs still present with status COMPLETED after `install-apks` of a new build). In local testing only |
| 10 | Manifest side effects | The merged manifest (read with `bundletool dump manifest`) gains `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `WAKE_LOCK`, `ACCESS_NETWORK_STATE`, `RECEIVE_BOOT_COMPLETED` from the asset-delivery and WorkManager dependencies. **`INTERNET` is not added.** The foreground-service permissions may trigger a Play Console declaration. This conflicts with the "no unnecessary permissions" goal and needs a follow-up (try `tools:node="remove"` and re-test fetch) |

## 3. Results, S7 (pronunciation)

| # | Question | Result |
|---|---|---|
| 1 | Does the SDK pick the recording first? | Yes. `sdk.speak('nhà', vi)` returned `source = localAsset`, `provider = pack-audio` and played the clip |
| 2 | Does the clip play to the end? | The player reported its completion event 1,191 ms after start. The clip is a 3,239-byte MP3, region "Hà Nội", listed duration 747 ms. `getDuration` returned null |
| 3 | Does device TTS work? | English (en-US), Vietnamese (vi-VN) and German (de-DE): `isLanguageAvailable` true, `setLanguage` 1, speak completed after 1.25 to 1.56 s, with the Samsung TTS engine (`com.samsung.SMT` 3.5.01.69) |
| 4 | Chinese TTS | **Not available on this device.** `isLanguageAvailable('zh-CN')` was false and `setLanguage` returned 0, yet my adapter reported success because it ignored that result. The production adapter must check availability and return a failure so the UI can say "no Chinese voice installed" and offer a link to the system settings |
| 5 | Is it audible? | **Yes, confirmed by the device owner on 2026-12-22**: the recorded clip for "nhà" and the device voice for "hello", "xin chào" and "Haus" were heard. The automated test itself only proves events and return codes. Chinese was not audible because no voice is installed (row 4) |

## 4. Consequences for the documents

- ADR 0004 and the dataset document: the Android design is workable with symlinks. Language pack groupings stay as proposed. The CI and release steps must include the R8 keep rules and a release-build start test.
- LKP task L2 (multi-directory `openBundledPacks`) drops from required to optional if the symlink approach holds on real Play delivery.
- Risk R-02 is reduced to Medium. Risk R-18 gets a new device note (97 % full storage on the test phone).
- New items: foreground-service permission review, Chinese TTS availability handling, a check on very low free space before installing packs.
- Performance target P-07 (first-run preparation) stays provisional until measured on the full 2.9 GB.

## 5. Not tested, and what would test it

| Gap | How to close it |
|---|---|
| Real Play delivery (download, patch updates, behavior when the user clears storage or Play moves the files) | Upload to an internal test track in Play Console (needs the developer account). Then re-run this spike |
| ~~Audibility of recording and TTS~~ | Done: confirmed by the device owner |
| Full 2.94 GB timing and storage on a phone with 8 GB free | Add all four languages to the asset packs |
| Behavior with a corrupted pack file on the device | Flip a byte in a delivered file via a debug build and observe `packProblems` |
| Removing the extra permissions | Add `tools:node="remove"` for them and repeat steps 3 to 8 |
| Other Android versions and a low-RAM device | Add devices (OQ-6) |
