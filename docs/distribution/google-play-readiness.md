# Google Play readiness

Verification date for sourced facts: **2026-12-22**. Items marked *Unverified* come from general knowledge and must be re-checked in Play Console at submission time because policies change.
Sources: [research sources](../research-sources.md).

## 1. Requirements verified from official pages

| Requirement | Detail | Source |
|---|---|---|
| Target API level | From 2026-08-31, new apps and app updates must target Android 16 (API 36) or higher. Extension to 2026-11-01 existed only for existing apps | Play Console Help, target API level requirement |
| Flutter default | Flutter 3.47.2 templates set `targetSdk = 36`, `minSdk = 24`, `compileSdk = 36` (read from the installed Flutter tool, 2026-12-22) | Local file `FlutterExtension.kt` |
| Developer account | One-time US$25 registration fee; government ID and a credit or debit card in the legal name may be required; account types personal and organization | Play Console Help, create a developer account |
| New personal accounts testing | Personal accounts created after 2023-11-13 must run a closed test with at least **12 testers opted in continuously for 14 days** before applying for production access. Internal testing is optional; open testing and production are locked until then | Play Console Help, testing requirements |
| Size limits | Base module 500 MB; each asset pack 1.5 GB; on-demand and fast-follow asset packs 30 GB in total; max 100 asset packs; total 34 GB; over 200 MB shows a cellular-data warning; compressed download size counts | Play Console Help, size limits |
| Asset delivery modes | install-time (split APK, counts toward app size), fast-follow (starts after install, not counted), on-demand (while running). fast-follow and on-demand files are expanded into app storage and must be treated as read-only | Android Developers, Play Asset Delivery |
| Special permission policy | Sensitive permissions must be necessary to promoted core features; `SYSTEM_ALERT_WINDOW` is a special permission users enable in system settings | Play Console Help, permissions policy |

## 2. Package format and delivery

- **Android App Bundle** is the publishing format (apps still using APKs face a 100 MB limit). Build with `flutter build appbundle --release`.
- Asset packs per [dataset distribution](../architecture/dataset-distribution.md): `lang_en`, `lang_vi` fast-follow; `lang_de`, `lang_zh`, `audio_*` on-demand. Each must come with a Kotlin bridge that returns the asset pack folder; install-time packs are not used because SQLite cannot open files inside split APKs in place (LKP shipping document).
- 64-bit: Flutter builds arm64-v8a and x86_64 (verified in the probe APK, which also includes armeabi-v7a). Keep `minSdk` 24 unless testing shows a reason to raise it.
- Do not use APK expansion files (legacy).

## 3. Identity, signing and versioning

| Item | Plan |
|---|---|
| Application ID | Permanent once published. Proposal: `io.github.dienvu1008.quicklookup` (no domain ownership needed) or a domain-based id if the owner has one (OQ-3). The experiment used `dev.dienvu.ql_probe`, which must not be reused |
| Signing | Play App Signing (Google holds the app signing key); the project keeps an upload key outside the repository ([release process](../engineering/release-process.md)) |
| Version | `versionName` from `pubspec.yaml`; `versionCode` strictly increasing |
| Name | "Quick Lookup" is a generic name. A GTK app named `quick-lookup` exists on GitHub (103 stars) and a PowerToys plugin with a similar name; name availability and trademark need checking in Play Console and Partner Center (OQ-5). Consider a distinctive store title such as "Quick Lookup: Multilingual Dictionary" |

## 4. Store listing and compliance checklist

| Item | Status | Notes |
|---|---|---|
| Play Console account (personal or organization) | To do | Organization accounts are not subject to the 12-tester rule as worded (that rule applies to personal accounts); an organization account needs a D-U-N-S number (*Unverified*). Decide in OQ-9 |
| Closed test with 12 or more testers for 14 days | To do | Start recruiting during Phase 01 step 6. Keep the feedback log for the production-access form |
| Privacy policy URL | To do | Required (*Unverified* wording, standard Play requirement). See [privacy](../engineering/privacy-and-security.md) |
| Data safety form | To do | Expected answers: no data collected, none shared; confirm what Play Asset Delivery and Play Core collect (the PAD page lists device metadata and app version used by Google for delivery) |
| Content rating questionnaire | To do | Dictionary content comes from Wiktionary and Tatoeba and may contain vulgar words and sentences; answer honestly. Consider an optional "hide offensive entries" setting if the data marks them (*not verified in dataset*) |
| Target audience and content | To do | Adults and teens; not designed for children |
| App access declaration | None needed | No login |
| Permissions declarations | None expected | Verify with the merged manifest in CI |
| Ads declaration | No ads | |
| Store assets | To do | App icon 512×512, feature graphic 1024×500, at least 2 phone screenshots (*Unverified* dimensions; confirm in Play Console), short description (80 chars) and full description (4,000 chars) |
| Localization of the listing | To do | English and Vietnamese |
| Third-party licenses and attribution | To do | In-app Credits and Licenses; link from the listing description |
| Large-app dialog | Informational | App over 200 MB shows a cellular warning |
| Pre-launch report and Android vitals | Use | Run the pre-launch report on the closed track |
| Accessibility | To do | See testing strategy |
| Rollback and hotfix | Defined | Staged rollout and halt; see release process |

## 5. Android-specific acceptance (maps to Phase 01 criteria)

A-13 Share and selection-menu entry; A-05 audio; A-10 offline; permission audit shows only default permissions; cold start and memory targets P-05, P-10, P-12.

## 6. Risks specific to Play

- First-time PAD with SQLite packs is unproven (spike S3).
- Closed-test recruitment can delay the first release by weeks. Start early.
- Content or "dictionary data from Wiktionary" may draw policy questions about attribution and user-generated content; the Credits screen and listing text address this.
