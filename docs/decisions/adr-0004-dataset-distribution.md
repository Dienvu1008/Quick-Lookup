# ADR 0004: Dataset distribution, versioning and installation

Status: Proposed (Phase 00). Date: 2026-12-22. Detail: [Dataset distribution](../architecture/dataset-distribution.md).

## Problem
Dataset Release 2026.12.18 is 2.94 GB on disk (1.46 GB gzip). Both stores have size limits and users have limited storage and bandwidth.
The packs must reach the SDK unchanged (size and SHA-256 are checked), and must not be committed to the code repository.

## Alternatives
| Option | Android | Windows | Notes |
|---|---|---|---|
| 1. Everything in the first install | Fast-follow asset packs for all 4 languages (about 1.46 GB download) | One MSIX with all 16 packs | Simple. Heavy for users who need one language |
| 2. Core only in the install, the rest downloaded later | Possible | Needs an own downloader and host | Core-only loses the long tail of rare words (ext adds 98,924 en lexemes to 33,404 core) |
| 3. Per-language packs; English and Vietnamese up front, German, Chinese and all audio on demand | PAD fast-follow + on-demand asset packs | Optional MSIX packages or one bundle (spike) | Matches the owner's likely first audience; needs a language manager screen |
| 4. Own CDN or GitHub Releases for packs | Not needed on Android | Possible | New recurring cost or terms-of-service risk for bandwidth. Not chosen for Phase 01 |

## Decision
Option 3 on Android, option 1 on Windows for the first release, both **subject to the spikes in the implementation plan**.

- Android: Android App Bundle with Play Asset Delivery. Asset packs: `lang_en` and `lang_vi` fast-follow (core + ext + media), `lang_de` and `lang_zh` on-demand
  (core + ext + media), and `audio_<lang>` on-demand. Each pack is below the 1.5 GB limit (verified). Install-time packs are not used because SQLite cannot open them in place (LKP shipping document).
- Windows: one MSIX containing the 16 packs (limit 25 GB, verified). If the spike shows an unacceptable install or update time, move audio packs to MSIX optional packages.
- The packs are shipped byte-identical with their `catalog.json`. The SDK verifies size and SHA-256.
- Three independent versions: app (`MAJOR.MINOR.PATCH+build`), SDK (git tag `sdk-vX.Y.Z`), dataset (`YYYY.MM.DD`). A compatibility table in the repository states which dataset range each app version accepts.
- Datasets are never committed. The repository holds only `catalog.json` hashes of the shipped release (a small text file) for release verification.

## Consequences
- Needs LKP tasks L2 (multi-directory open) and L4 (publish a dataset release) to avoid workarounds; see [SDK integration](../architecture/sdk-integration.md#6-proposed-lkp-tasks-not-done).
- A first-run "preparing dictionary" screen with progress is required (28 s desktop, 45 s phone per LKP).
- A language manager (install, remove, repair) is in Phase 01 scope for Android.

## Spike evidence (2026-12-22)
[Spike S3](../spikes/s3-s7-android.md) confirmed on a real phone, in bundletool local-testing mode, that fast-follow and on-demand asset packs holding the real vi packs can be opened in place by `openBundledPacks` through a directory of symlinks, that a missing on-demand pack is reported as `missing` while the rest works, and that the app must call `fetch` itself. It also found a release-build crash that needs R8 keep rules, and extra manifest permissions from the library. Real Play delivery is not yet tested.

## Assumptions
Most first users want English plus Vietnamese. Owner confirmation needed (OQ-2).

## Revisit when
Measured PAD behavior (file locations, update patching) breaks the SDK's verification, or store-reported size hurts installs.
