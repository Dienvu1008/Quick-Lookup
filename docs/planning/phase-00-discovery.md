# Phase 00: Discovery record

Date of investigation: 2026-12-22. Investigator: Kiro (agent session). Pending owner review.
Labels used in this repository: **Verified** (observed directly, command or source cited),
**Experimental** (result of a test run on one machine), **Recommendation**, **Open** (needs a decision or a spike).

## 1. LKP repository state (Verified)

| Item | Finding |
|---|---|
| Local working copy | `C:\Users\Dienv\Desktop\Workspace\Language Knowledge Platform` (used as is; no clone made) |
| Remote | `https://github.com/Dienvu1008/Language-Knowledge-Platform` (public, default branch `main`) |
| Branch and HEAD | `main` at `8d2df0d14cd858afd87b2b615fbc7171665a576d`, "Release readiness task 8: SDK 0.9.0", 2026-12-21 |
| Synchronization | `git ls-remote origin` returns the same SHA for `HEAD`, `refs/heads/main` and `refs/tags/sdk-v0.9.0^{}`. `git status -sb` shows `main...origin/main`, no ahead/behind, no uncommitted changes |
| Tags | `sdk-v0.9.0` (annotated, points at HEAD), `data-2026.12.08` (an older dataset release). Dataset release 2026.12.18 has no tag and is not published anywhere. It exists only in `C:\Users\Dienv\lkp-data` |
| SDK version | `packages/lexicon_sdk/pubspec.yaml` says `0.9.0`, `resolution: workspace`, `sdk: ^3.6.0`, `publish_to: none` |
| Packages | `ai_engine`, `import_pipeline`, `learning_engine`, `lexicon_core`, `lexicon_data`, `lexicon_interactive_text`, `lexicon_sdk`, `lexicon_search`, `reference_client`, `speech_engine` (10 packages, one Dart pub workspace) |
| CI | One workflow `ci.yml`: `full-suite` (layering check, `dart analyze --fatal-infos`, all package tests, benchmark smoke), `build` (reference client for linux, apk, windows, macos, ios), `phase-gate`. Ruleset "main: require phase-gate". The last eight successful runs all passed |
| License | **No LICENSE file** in the repository. `gh api repos/.../Language-Knowledge-Platform` returns `license: null`. See [ADR 0006](../decisions/adr-0006-license.md) |
| Repository size | about 45 MB (affects the cost of a git dependency: small) |

Documentation and reports matched the implementation on every point checked:
SDK 0.9.0, dataset 2026.12.18, 16 packs, 2,943,115,264 bytes (2.94 GB). The sums of `catalog.json` sizes match the
bundle document. One gap: the repository's `docs/releases/2026.12.18-bundle.md` is a local-data claim that a
reader cannot reproduce from GitHub, because no dataset release has been published.

### Measured LKP CI durations (Verified, GitHub API, last 8 successful runs)

| Job | Range | Typical |
|---|---|---|
| `full-suite` (ubuntu) | 205 to 369 s | about 240 s |
| `build (apk)` | 240 to 302 s | about 270 s |
| `build (windows)` | 201 to 364 s | about 220 s |
| `build (macos)` | 168 to 314 s | about 270 s |
| `build (ios)` | 155 to 268 s | about 180 s |
| `build (linux)` | 76 to 109 s | about 95 s |

LKP runs all of these on every push and every pull request. Quick Lookup targets two platforms, so it can
drop three of the five builds and avoid running builds on documentation-only changes.
See [CI/CD strategy](../engineering/ci-cd-strategy.md).

## 2. Dataset inventory (Verified, read-only)

`C:\Users\Dienv\lkp-data` was inspected without modification (sizes of all 27 files in `packs-2026.12.18` were
identical before and after the SDK experiments; no `-wal`, `-shm` or state files were created there).

| Directory or file | Content |
|---|---|
| `packs-2026.12.18/` | `catalog.json` (catalogVersion 1, sourceRelease 2026.12.18) and 16 pack files, plus manifests and reports |
| `release-2026.12.18/` | master `knowledge_2026.12.18.sqlite` (10.9 GB, before splitting), `release_history.sqlite`, `release_metadata.sqlite` (build inputs; not for shipping) |
| `selection-2026.12.18/` | vocabulary tiers (core/ext per lexeme) and frequencies |
| `kaikki/`, `tatoeba/`, `wordfreq/`, `cedict/`, `wordlists/`, `media/`, `audio-cache/` | raw source inputs |
| `README.txt`, `*.ps1`, `*.json` | build scripts, configs, benchmark scripts |

### Packs in `catalog.json`

| Language | core | ext (needs core) | audio (needs core) | media (needs core) |
|---|---|---|---|---|
| en | 432,648,192 B, 33,404 lexemes, 158,878 senses | 458,825,728 B, 98,924 lexemes | 228,560,896 B, 26,289 lexemes with audio | 5,840,896 B |
| de | 309,923,840 B, 23,412 lexemes, 85,688 senses | 482,029,568 B, 85,478 lexemes | 251,256,832 B | 7,606,272 B |
| vi | 131,706,880 B, 24,768 lexemes, 48,069 senses | 134,217,728 B, 34,305 lexemes | 14,454,784 B | 4,886,528 B |
| zh | 175,484,928 B, 21,449 lexemes, 113,624 senses | 273,321,984 B, 82,846 lexemes | 27,086,848 B | 5,263,360 B |

Tier totals (bytes on disk, gzip in brackets, from the bundle document): core 1,049.8 MB (451 MB),
ext 1,348.4 MB (605 MB), audio 521.4 MB (395 MB), media 23.6 MB (11 MB), all 2,943 MB (1,462 MB).

Facts that shape the product:

- **No word relations.** `wordRelation` is `0` in every core and ext pack. Synonyms, antonyms, word families and
  collocations are not in dataset 2026.12.18. The SDK API (`getRelations`) exists but returns nothing.
  Phase 01 must not promise these. They move to Phase 02 and depend on an LKP dataset task.
- **No `catalog.json` field for default or recommended installs.** Tiers are only `core`, `ext`, `audio`, `media`.
- Licenses recorded in the packs include CC-BY-SA-4.0, CC-BY-2.0-FR, CC0-1.0, and (through `dataSources()`) 15 distinct
  license ids across 36 data sources once audio and media packs are open.

## 3. SDK capabilities and limits observed (Experimental)

Details and commands are in [SDK integration](../architecture/sdk-integration.md). Summary:

| Area | Result |
|---|---|
| Open 16 real packs | Works. First open 28 s (SHA-256 of all files), second open about 2.8 s in the probe |
| Search, four languages, Traditional and Simplified | Works. Warm p50 45 ms, p95 210 ms, max 328 ms (Windows desktop) |
| Interactive lookup | Works. Multiword tokens are recognized (`give up`, `last year`, `out of`, `tiếng Anh`) |
| German | Separable verbs (`Ich rufe dich an` returns `anrufen` first) and compound parts work |
| Chinese | Word segmentation works; single characters appear as `characterPart` candidates |
| Context-aware sense choice | **Weak.** `relevance` was 0 for six of seven sample sentences; only `bank` in a river sentence scored 1. Every result reported `isAmbiguous = true`. Treat contextual disambiguation as "show candidates, ranked" not "pick the right sense" |
| Saved items, collections, tags, notes, history, backup | Works and persisted across reopen |
| Audio clips, illustrations | Available through `knowledge.getAudioClips` and `getIllustrations`. The SDK does not play them; the app must |
| Native TTS | The SDK defines `NativeOsTtsProvider`. It ships no Flutter adapter. The reference client has one (108 lines). Quick Lookup writes its own |
| Credits | `dataSources()` returned 36 sources; `requiredLicenseTexts()` returned 2 texts |
| ASR, pronunciation assessment, AI | Interfaces only; capability reports `unavailable` without a provider |

## 4. Scope boundary of this phase

Per the assignment, no change was made to LKP source, tags or datasets. Proposed LKP changes are listed in
[SDK integration, section 6](../architecture/sdk-integration.md#6-proposed-lkp-tasks-not-done) as separate tasks.
