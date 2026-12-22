# Research sources

All pages were fetched on **2026-12-22**. Store and platform policies change; re-verify before each submission.
"Used for" says which statement in this repository depends on the page.

## Verified from official pages

| Topic | URL | Used for |
|---|---|---|
| Google Play target API level | https://support.google.com/googleplay/android-developer/answer/11926878 | New apps and updates must target API 36 from 2026-08-31 |
| Google Play testing for personal accounts | https://support.google.com/googleplay/android-developer/answer/14151465 | Closed test with 12 testers for 14 days |
| Google Play developer account | https://support.google.com/googleplay/android-developer/answer/6112435 | US$25 one-time fee, identity verification |
| Google Play size limits | https://support.google.com/googleplay/android-developer/answer/9859372 | Base 500 MB, asset pack 1.5 GB, 30 GB on-demand and fast-follow |
| Play Asset Delivery | https://developer.android.com/guide/playcore/asset-delivery | Install-time, fast-follow, on-demand behavior |
| Play permissions policy | https://support.google.com/googleplay/android-developer/answer/16558241 | Special permissions and `SYSTEM_ALERT_WINDOW` wording |
| Android `Intent` reference | https://developer.android.com/reference/android/content/Intent | `ACTION_PROCESS_TEXT`, `ACTION_SEND` exist (API 23 for process text) |
| Microsoft Store developer account | https://learn.microsoft.com/en-us/windows/apps/publish/partner-center/open-a-developer-account | No registration fee in the new flow; identity verification |
| Microsoft Store app package requirements | https://learn.microsoft.com/en-us/windows/apps/publish/publish-your-app/msix/app-package-requirements | 25 GB limit, Store re-signing, version numbering, rollback |
| Flutter Windows distribution | https://docs.flutter.dev/platform-integration/windows/building | MSIX via the `msix` package |
| GitHub Actions billing | https://docs.github.com/en/billing/concepts/product-billing/github-actions | Standard runners free in public repositories; cache 10 GB |
| GitHub secret scanning | https://docs.github.com/en/code-security/secret-scanning/introduction/about-secret-scanning | Free for public repositories |
| Dependabot supported ecosystems | https://docs.github.com/en/code-security/dependabot/ecosystems-supported-by-dependabot/supported-ecosystems-and-repositories | `pub` and `github-actions` supported |
| Dependabot options | https://docs.github.com/en/code-security/dependabot/working-with-dependabot/dependabot-options-reference | `allow`, `ignore`, `update-types`, open PR limit |

## Local sources (Verified)

LKP repository at commit `8d2df0d` (docs: `sdk-design.md`, `shipping-packs.md`, `releases/2026.12.18-bundle.md`, `adr/0016-share-alike-distribution.md`, `implementation-status.md`, `.github/workflows/ci.yml`);
`C:\Users\Dienv\lkp-data\packs-2026.12.18\catalog.json`; `reference_client/benchmark/results/device_sm-n975f_2026.12.18.md`;
Flutter tool file `FlutterExtension.kt` (default `targetSdk` 36, `minSdk` 24); GitHub API job timings of LKP workflow runs.

## Fetch attempts that returned nothing useful (so related statements are Unverified)

| URL | Statement left unverified |
|---|---|
| https://learn.microsoft.com/en-us/windows/uwp/packaging/app-capability-declarations | `runFullTrust` restricted capability review |
| https://developer.android.com/about/versions/10/privacy/changes | Android 10 background clipboard restriction |

## To research before the corresponding implementation step

Play data safety form and store listing asset specifications; Microsoft Store certification policies for desktop apps (hooks, input synthesis); Windows UI Automation `TextPattern` coverage in browsers; Android `TileService` and clipboard behavior on Android 14 to 16; `msix` package options; current versions of `flutter_riverpod`, `go_router`, `window_manager`; CodeQL language support for Kotlin and C++.
