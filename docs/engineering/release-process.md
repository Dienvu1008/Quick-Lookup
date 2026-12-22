# Release process

## 1. Versions and tags

| Item | Rule |
|---|---|
| App version | `MAJOR.MINOR.PATCH+BUILD` in `pubspec.yaml`. Git tag `v1.0.0` on the release commit. First public release is `1.0.0` |
| Android | `versionName` = `1.0.0`, `versionCode` = BUILD, strictly increasing across all tracks |
| Windows MSIX | `1.0.BUILD.0`. The fourth part must be `0`; the Store may change it (Verified, Microsoft Learn). BUILD is limited to 0 to 65535 |
| SDK | `sdk-v1.0.0` expected before release; if the release uses `sdk-v0.9.x`, record the exception in the changelog |
| Dataset | `2026.12.18` or later; listed in `docs/compatibility.md` |
| Branches | `main` always releasable. Feature branches and pull requests. `release/1.0.x` only for hotfixes after 1.0.0 |

## 2. Release train

1. Freeze: all P0 issues closed; `CHANGELOG.md` entry written; compatibility table updated.
2. Tag `v1.0.0-rc.1`. The `release` workflow builds signed Android AAB and MSIX, runs the full suite, the license check, the dataset check against real packs, and attaches artifacts and a SHA-256 list to a draft GitHub release. No dictionary data is attached to the GitHub release.
3. Internal testing on reference devices with the manual plan.
4. Android: upload to the internal track, then the closed track; staged rollout in production after approval (start low, widen on healthy vitals).
5. Windows: submit to Partner Center; use a package flight first if available; then the public submission.
6. Tag `v1.0.0` when the stores accept. Publish the GitHub release notes from `CHANGELOG.md`.

## 3. Signing and secrets

| Platform | Mechanism | Where the secret lives |
|---|---|---|
| Android | Play App Signing: Google holds the app signing key; the project holds an **upload key** (keystore) | Upload keystore and passwords in the GitHub `release` environment (encrypted secrets) and a copy offline in the owner's password manager. Never in the repository |
| Windows (Store) | MSIX needs no CA certificate for Store submission; the Store re-signs it (Verified, Microsoft Learn) | No secret |
| Windows (direct download, optional) | Needs a certificate trusted by Windows (Authenticode or MSIX signing) | A code-signing certificate is a paid item; defer until a non-Store channel is needed |
| Play API uploads (optional) | Service account JSON | `release` environment only; manual upload is acceptable for 1.0 |

## 4. Upgrade behavior

- User data survives updates (User Database migrations are all-or-nothing in the SDK). Downgrades are refused with a message because the User Database is newer.
- A new app build that changes `appVersion` triggers one verification pass of the packs (28 s desktop in the probe).
- Android: fast-follow and on-demand packs are patched by Play. After an update the app must handle "packs not ready yet" with the repair screen, not a crash.
- Windows: the MSIX update replaces the package folder including packs (delta behavior of the Store is to be observed in spike S4).
- Uninstall: Windows MSIX removes the package; user data in the package's local store is removed with it, so the backup feature and a clear message in Settings matter. Android removes app data with the app unless Auto Backup restores it.

## 5. Hotfix and rollback

| Situation | Action |
|---|---|
| Bad Android release in staged rollout | Halt the rollout in Play Console; ship `1.0.x+BUILD` from `release/1.0.x` |
| Bad Windows release | Roll back to the previous package in Partner Center (Store supports choosing a previous package, Verified in the version-numbering guidance) while the fix is prepared |
| Data-affecting bug | Release a fix first; do not roll forward a schema change that could not be reversed; keep the previous build's migration compatibility |
| Dataset problem | New dataset release in a new app build; the compatibility table decides which builds accept it |

## 6. Checklist before pressing submit

- [ ] Release CI green on the tag; artifacts hashed
- [ ] Real-pack verification output attached to the release
- [ ] Manual plan signed off on all reference devices
- [ ] Store checklists complete ([Google Play](../distribution/google-play-readiness.md), [Microsoft Store](../distribution/microsoft-store-readiness.md))
- [ ] Privacy policy URL live
- [ ] Credits screen verified against `dataSources()`
- [ ] `CHANGELOG.md`, compatibility table and README updated
