# Compatibility

The application, the SDK and the dataset are versioned independently ([ADR 0004](decisions/adr-0004-dataset-distribution.md)).
Each row states what one application version is built and tested with. Release CI checks the shipped `catalog.json` against this table.

| App version | SDK tag (`lexicon_sdk`) | Resolved commit | Dataset releases accepted | Shipped dataset | Status |
|---|---|---|---|---|---|
| 0.1.0 (development) | `sdk-v0.10.0` | `3a43601b76c2f927ff2a8a9e7a7a7c231dff2cb7` | 2026.12.18 | none yet (packs read from a development path) | Phase 01 step 4; `sdk-v0.9.0` (`8d2df0d`) up to step 4 |

Rules:
- An SDK upgrade is its own pull request that changes `ref` in `pubspec.yaml`, `AppInfo.sdkTag`, this table and `pubspec.lock` together.
- A new dataset release is accepted only after the real-pack verification script passes for it.
- Before 1.0.0 of the SDK, a minor SDK bump may break the API (LKP semver rule 2).
