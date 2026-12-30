# Release checklist (Phase 01 step 8)

Status on 2026-12-25. "Owner" items need a decision or an account; the others are done or can be done without one.

## Done

| Item | Where |
|---|---|
| App icon from the owner's artwork: title text and the generator's corner mark removed, a simpler glyph for 16 to 32 px, Android adaptive icon (background and foreground layers, picture inside the safe zone), Windows `.ico`, MSIX logos, Play 512 × 512 | `tool/branding/make_icons.ps1`, `assets/branding/`, `android/app/src/main/res/mipmap-*`, `windows/runner/resources/app_icon.ico`, `windows/msix/Assets` |
| MSIX package from the repository, with the Partner Center identity, `runFullTrust`, a start-at-sign-in `StartupTask` (off by default, starts with `--background`) and the 16 packs | `windows/msix/AppxManifest.xml`, `tool/windows/make_msix.ps1`; 0.1.0.0 built and validated by `makeappx` (1,437 MB with packs) |
| Store listing drafts, English and Vietnamese | [store-listing.md](store-listing.md) |
| Privacy policy draft and Play Data safety answers | [privacy-policy.md](privacy-policy.md) |
| Acceptance A-01 to A-15 | `docs/verification/` step records |

| Windows release package 1.0.0.0 (unsigned for the Store, plus a test-signed copy), app-local VC++ runtime, no development path inside | [microsoft-store-submission.md](microsoft-store-submission.md); built 2026-12-29 |
## Windows: next steps
The submission steps, field by field, are in [microsoft-store-submission.md](microsoft-store-submission.md). Remaining owner items for Windows: merge the pull request, run WACK as administrator, privacy policy URL and contact email, screenshots, artwork terms, then Partner Center.
## Owner decisions

| Item | Why it is needed | Proposal |
|---|---|---|
| Android upload key | Play App Signing needs an upload key; it must never be in the repository | Generate with `keytool` outside the repository; passwords in the owner's password manager and the GitHub `release` environment ([release process](../engineering/release-process.md)) |
| Google Play Console account | Upload, internal and closed testing. New personal accounts need a closed test with at least 12 testers for 14 days before production | Open now; it takes calendar time |
| Privacy policy URL | Both stores require it | Decided 2026-12-29: GitHub Pages, https://dienvu1008.github.io/Quick-Lookup/privacy.html, live after PR #17 is merged |
| Version of the first release | Store version, and LKP's `sdk-v1.0.0` (OQ-10) | 1.0.0 with `sdk-v1.0.0` |
| Contact email | Store listing and privacy policy | Decided 2026-12-29: tgb19870810@gmail.com |
| Artwork terms | The source picture was made with an AI image generator (file name and corner mark) | Owner confirms the generator's terms allow use as a commercial app icon |

## Still to do

| Item | Depends on |
|---|---|
| Release signing config in `android/app/build.gradle.kts` reading `key.properties` (ignored by git) | Upload key |
| Play Console: foreground-service declaration for the asset-delivery `FOREGROUND_SERVICE_DATA_SYNC` (risk R-22), content rating, target audience, Data safety, listing | Play Console |
| Feature graphic 1024 × 500 and screenshots | Final icon approval |
| Windows App Certification Kit on the new package (needs administrator rights) | Owner UAC |
| Partner Center submission with the certification notes for `runFullTrust` | Version decision |
| Release pipeline dry run (signed artifacts from CI) | Upload key, secrets |
