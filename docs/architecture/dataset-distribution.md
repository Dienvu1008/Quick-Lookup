# Dataset distribution

Decision record: [ADR 0004](../decisions/adr-0004-dataset-distribution.md). Status: Proposed, subject to spikes S3 and S4.
Source of numbers: `C:\Users\Dienv\lkp-data\packs-2026.12.18\catalog.json` and LKP `docs/releases/2026.12.18-bundle.md`.

## 1. Sizes (Verified from catalog and bundle document)

Bytes on disk. "gzip" is the LKP measurement (.NET GZipStream, level Optimal), a proxy for store download size.

| Tier | en | de | zh | vi | Total | gzip total |
|---|---|---|---|---|---|---|
| core | 432.6 MB | 309.9 MB | 175.5 MB | 131.7 MB | 1,049.8 MB | 451 MB |
| ext | 458.8 MB | 482.0 MB | 273.3 MB | 134.2 MB | 1,348.4 MB | 605 MB |
| audio | 228.6 MB | 251.3 MB | 27.1 MB | 14.5 MB | 521.4 MB | 395 MB |
| media | 5.8 MB | 7.6 MB | 5.3 MB | 4.9 MB | 23.6 MB | 11 MB |
| **All** | 1,125.9 MB | 1,050.8 MB | 481.2 MB | 285.3 MB | **2,943.1 MB** | **1,462 MB** |

Audio MP3 barely compresses (en audio 68 %, de 82 % of original size).

## 2. Install profiles compared

| Profile | On disk | Download (gzip) | What users lose | Verdict |
|---|---|---|---|---|
| Full, all 16 packs | 2.94 GB | 1.46 GB | nothing | Simple. Heavy for one-language users |
| core+ext+media, all languages | 2.42 GB | 1.07 GB | recorded audio (TTS still works) | Good Windows alternative |
| core only, all languages | 1.05 GB | 0.45 GB | long-tail words (en has 98,924 extra lexemes in ext), audio | Too thin for a "universal" dictionary |
| en + vi core+ext+media | 1.17 GB | 0.51 GB | de, zh, audio | **Android up-front set** |
| One language, core+ext+media | 0.27 to 0.90 GB | 0.12 to 0.39 GB | other languages | Android on-demand unit |

German and Chinese lookups reach Vietnamese through indirect translation via English senses (`getTranslationsByLanguage` with `includeIndirect`).
The English packs are therefore the pivot and must be installed whenever de or zh is installed with Vietnamese display. The language manager enforces this.

## 3. Android

- Android App Bundle (AAB). Base module has code only; per-ABI splits reduce the 46 MB universal APK measured in the probe.
- Play Asset Delivery. Delivery modes (Verified, developer.android.com): `install-time` packs are served as split APKs and cannot be opened by SQLite in place; `fast-follow` downloads right after install and does not count toward the listed app size; `on-demand` downloads while the app runs.
- Limits (Verified, Play Console Help, 2026-12-22): base module 500 MB, each asset pack 1.5 GB, fast-follow and on-demand packs 30 GB in total, 100 asset packs per bundle, an app over 200 MB shows a mobile-data warning dialog.

| Asset pack | Delivery | Content | Raw | gzip (approx.) |
|---|---|---|---|---|
| `lang_en` | fast-follow | en core, ext, media + `catalog.json` | 897 MB | 393 MB |
| `lang_vi` | fast-follow | vi core, ext, media | 271 MB | 115 MB |
| `lang_de` | on-demand | de core, ext, media | 799 MB | 352 MB |
| `lang_zh` | on-demand | zh core, ext, media | 454 MB | 206 MB |
| `audio_en`, `audio_de`, `audio_zh`, `audio_vi` | on-demand | audio packs | 229 / 251 / 27 / 14 MB | 156 / 207 / 22 / 10 MB |

Each pack is under 1.5 GB even uncompressed. Total 2.94 GB raw, well under 30 GB.

Runtime:
1. A small Kotlin bridge calls the asset pack manager for each pack's folder and returns paths to Dart.
2. Dart gathers the folders. `openBundledPacks` takes one directory, so the app creates a directory of symlinks to the files of all asset-pack folders plus one `catalog.json` and opens that. This worked in [spike S3](../spikes/s3-s7-android.md) without copying data. A catalog that lists packs which are not installed makes the SDK report them as `missing`, so the app filters those by the languages the user chose. Proposed LKP task L2 would still make this cleaner.
3. Files delivered by PAD may be moved or invalidated after updates; treat them as read-only, re-resolve paths on every start, and show repair when a pack disappears.

Not yet verified (the first part of spike S3 used local-testing mode only): free-space requirement during asset update, behavior when the user clears storage, whether the asset delivery library needs the `INTERNET` permission, behavior on devices without Play services (not a Phase 01 target).

## 4. Windows

- One MSIX with `packs/` beside the executable. Verified limit: 25 GB per `.msix`/bundle (Microsoft Learn, app package requirements). Download about 1.46 GB, install 2.94 GB.
- The Microsoft Store installs packages under a read-only `WindowsApps` location. The SDK opens packs read-only, which should work, but SQLite sidecar-file behavior on that location is untested; spike S4 verifies it with an installed MSIX.
- If install or update time is unacceptable, move audio packs to MSIX optional packages or fall back to the core+ext+media profile with audio on request. The decision waits for spike S4 measurements.

## 5. Versioning

| Component | Scheme | Source of truth | Example |
|---|---|---|---|
| Application | SemVer plus build number: `1.0.0+7`. Android `versionCode` = build number. MSIX `1.0.7.0` (fourth part reserved for the Store, verified) | `pubspec.yaml` | `1.0.0+1` |
| SDK | LKP git tag `sdk-vMAJOR.MINOR.PATCH` | `pubspec.yaml` `ref` and `pubspec.lock` | `sdk-v0.9.0` (to become `sdk-v1.0.0` at first release) |
| Dataset | `YYYY.MM.DD` Dataset Release | `catalog.json` `sourceRelease` | `2026.12.18` |

A `docs/compatibility.md` table (created at the first implementation task) states, per app version, the SDK tag and the accepted dataset release range. Release CI fails if an app build ships a dataset outside its declared range.

## 6. Updates, damage and recovery

- **Update:** a new Dataset Release ships with a new app version (LKP's documented model). The new `appVersion` makes the SDK verify the new files once. The User Database persists; records missing from the new release become orphaned with snapshots.
- **Missing or damaged pack:** `packProblems` lists the pack and every pack that depends on it. The UI names the language, keeps other languages working, and offers Repair. Repair on Android re-requests the asset pack; on Windows it points to "Repair" in Apps settings or reinstalling from the Store (spike confirms the most direct path).
- **Verification cost:** first start per app version reads 2.9 GB (28 s on the desktop in the probe). Show a preparation screen. Task L3 would make this per language.
- **Rollback:** store-level rollback (Play halts a rollout, the Store can roll back to an earlier package). User data is preserved because the User Database migrates forward and refuses to open when newer than the app; the app must show a clear message and not overwrite it.
- **Integrity:** packs are never modified, renamed or re-compressed. `catalog.json` is copied unchanged.

## 7. Future on-demand languages

New languages arrive as new Dataset Releases with new pack ids. Android adds `lang_<code>` on-demand asset packs. Windows needs a decision between optional packages and a self-hosted download; compare cost and operations then (OQ-7). `PackManager.install` and `PackCatalog.plan` already support add, update and removal with dependency checks.

## 8. Repository rules

No pack, sample dataset above a few hundred KB, or raw dump is committed. The repository stores only: `catalog.json` hashes of each shipped release (text), the compatibility table, and scripts that verify a local pack directory.
