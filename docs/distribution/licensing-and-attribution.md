# Licensing and attribution

Not legal advice. LKP's ADR 0016 states that no legal review was made of the code/data separation; this document repeats that caveat (OQ-1).

## 1. Layers and their licenses

| Layer | License | Source of truth |
|---|---|---|
| Quick Lookup source code | Apache-2.0 ([ADR 0006](../decisions/adr-0006-license.md)), `LICENSE` and `NOTICE` | This repository |
| LKP source code (the SDK) | Apache-2.0, approved by the owner on 2026-12-24 (task L1); LKP PR #4 adds `LICENSE`, `NOTICE` and LKP ADR 0017 and is waiting for review. Until it is merged the repository has no license file | LKP repository |
| Dictionary packs (`<lang>-core`, `<lang>-ext`) | CC BY-SA 4.0, with per-source attribution (Wiktionary via Kaikki.org, CC-CEDICT, wordfreq, NGSL and others, Tatoeba CC BY 2.0 FR and CC0) | `pack_source` table in each pack; `sdk.dataSources()` |
| Audio and media packs | A collection. Each recording or picture keeps its own license (CC BY-SA, CC BY, CC0, public domain, Apache-2.0) and credit | `media_asset`; `AudioClip.license`, `Illustration.license` |
| Flutter and Dart packages | Mostly BSD-3-Clause and MIT; verified per release by the license check | `pubspec.lock` |
| App icon, screenshots, store texts | Owner's own work or permissively licensed; nothing proprietary in the repository | Repository |

Probe result: `dataSources()` returned 36 sources with 15 distinct license ids: Unicode-3.0, CC-BY-2.0-FR, CC-BY-2.5, CC-BY-3.0, CC-BY-3.0-US, CC-BY-4.0, CC-BY-SA-2.0-UK, CC-BY-SA-2.5, CC-BY-SA-2.5-PL, CC-BY-SA-3.0, CC-BY-SA-3.0-US, CC-BY-SA-4.0, CC0-1.0, PD, Apache-2.0. `requiredLicenseTexts()` returned 2 texts that must ship in full.

## 2. What the application must do

1. A **Credits and Licenses** screen built from `sdk.dataSources()`, grouped by source, showing name, version, attribution text, license (linked via `DataSource.licenseUrl`), home page, and the packs that carry the source.
2. Ship the full texts returned by `requiredLicenseTexts(dataSources)` from `package:lexicon_sdk/licenses.dart`.
3. State that the dictionary data may be reused under CC BY-SA 4.0 (LKP ADR 0016), and state that the data was adapted (selection, merging, re-encoding of recordings, minified SVGs).
4. For each audio clip and illustration shown, make the credit reachable from the item (`AudioClip.credit`, `Illustration.credit`).
5. Show a per-entry source link using `sdk.attributionForLexeme` / `attributionForSense`.
6. Include an open-source licenses page for packages (Flutter's `LicenseRegistry`) and the project's own notices.
7. If illustrations are shown, ship the licenses listed in LKP `docs/data-sources-and-licensing.md` (the SDK's note on media packs).
8. Reflect the same statements in the Play and Store descriptions ("Dictionary data from Wiktionary, CC-CEDICT, Tatoeba and others; see Credits").

A CI check fails the release if the Credits screen's source list differs from `dataSources()` on the shipped packs.

## 3. Project license evaluation

See [ADR 0006](../decisions/adr-0006-license.md). Summary: dependencies seen are permissive, so Apache-2.0 for Quick Lookup is compatible; the upstream LKP license (Apache-2.0, task L1) is approved and in review. The data license (CC BY-SA 4.0) is isolated from code by distributing packs as separate data files read at run time.

## 4. Risk: store packaging and CC BY-SA

CC BY-SA 4.0 section 2(a)(5)(C) forbids applying effective technological measures that restrict recipients from exercising the licensed rights. Store packaging may place the pack files in locations ordinary users cannot read (the Windows `WindowsApps` folder is access-restricted; Android app storage is private). Whether this is a measure within the license's meaning is a legal question.
Practical mitigation, to be confirmed by counsel: publish the same packs publicly with their checksums as a dataset release (LKP task L4), link to it from the Credits screen and the store listing, and optionally add an "Export dictionary data" action. This also solves the CI problem of having no public dataset.

## 5. Repository hygiene for a public repo

No packs, no raw source dumps, no third-party artwork without a recorded license, no screenshots containing third-party content. The `.gitignore` blocks `*.sqlite`, `packs/`, keystores and certificates. A `NOTICE` file is added with the first release listing packages and their licenses (generated).
