# SDK integration

How Quick Lookup consumes `lexicon_sdk`, with the experiment that supports the choice.
Decision record: [ADR 0002](../decisions/adr-0002-sdk-consumption.md).

## 1. Experiment setup (Experimental)

| Item | Value |
|---|---|
| Date | 2026-12-22 |
| Machine | Windows 11 Pro 23H2 (10.0.22631), 12 logical processors, SSD |
| Toolchain | Flutter 3.47.2 stable, Dart 3.13.2, Visual Studio Community 2026 18.13, Windows SDK 10.0.26100, Android SDK platform 37 with build-tools 38.0.0-rc1, Gradle 9.3.1, bundled JDK 25. `flutter doctor` reports Android licenses "unknown"; the APK build still succeeded |
| Consumer | A new Flutter app created outside both repositories, then committed as [`experiments/sdk-consumer-probe`](../../experiments/sdk-consumer-probe/README.md) |
| Dependency | `lexicon_sdk: git: {url: https://github.com/Dienvu1008/Language-Knowledge-Platform.git, ref: sdk-v0.10.0, path: packages/lexicon_sdk}` |
| Data | The real packs, `C:\Users\Dienv\lkp-data\packs-2026.12.18` (16 packs, 2.94 GB), opened read-only with `openBundledPacks` |

## 2. Results

| # | Test | Result |
|---|---|---|
| 1 | Dependency resolution | **Pass.** `flutter pub get` fetched `lexicon_sdk` and its seven sibling packages (`lexicon_core`, `lexicon_data`, `lexicon_search`, `lexicon_interactive_text`, `learning_engine`, `speech_engine`, `ai_engine`) from the same git ref. `pubspec.lock` pins `resolved-ref: 8d2df0d14cd858afd87b2b615fbc7171665a576d`. The `resolution: workspace` field in the dependency's pubspec files did not break resolution. Transitive packages: drift 2.36.0, sqlite3 3.9.3, and others from pub.dev |
| 2 | Flutter/Dart package resolution | **Pass** on Flutter 3.47.2 / Dart 3.13.2 (consumer constraint `sdk: ^3.10.0` because the Flutter template uses dot-shorthands) |
| 3 | `dart analyze --fatal-infos` | **Pass** on the committed probe. The analyzer also reports type errors against SDK types when they exist (tested). One earlier run reported "no issues" for code the compiler then rejected. The cause was not found; CI must run `pub get` before `analyze` |
| 4 | SDK initialization | **Pass.** `openBundledPacks` returned 16 packs, languages `[de, en, vi, zh]`, no pack problems. The TTS, ASR, pronunciation and AI capabilities report `unavailable` until providers are registered |
| 5 | Open real packs | First open **28.1 s** (SHA-256 of all 16 files). Second open with the verification state cached: **2.8 s** (LKP's own tool reports 1.2 s on the same class of machine) |
| 6 | Search and autocomplete | **Pass.** Scoped queries are fast; cross-language queries are slower (table below). Autocomplete 4 to 32 ms |
| 7 | Interactive and contextual lookup | **Pass for lookup, weak for disambiguation** (see [Phase 00 record](../planning/phase-00-discovery.md#3-sdk-capabilities-and-limits-observed-experimental)) |
| 8 | Saved vocabulary and history | **Pass.** Save sense, create collection, add item, tag, note, record history, export backup (217,088 bytes). Items and history were still present after reopening |
| 9 | Native TTS | **Compiles and links** on Android and Windows with a `NativeOsTtsProvider` over `flutter_tts` 4.2.5. **Audio output was not verified**: no Android device was attached and the Windows executable was only smoke-launched (alive after 6 s, 154 MB working set). Pack audio clips are returned (`getAudioClips`, e.g. 3 for "house") but the app must play them. **Open** |
| 10 | Credits and licensing | **Pass.** `dataSources()` returned 36 sources, 15 distinct license ids; `requiredLicenseTexts()` returned 2 texts |
| 11 | Android build | **Pass.** `flutter build apk --release`, 204 s, 46.0 MB universal APK. `libsqlite3.so` is bundled for arm64-v8a, armeabi-v7a and x86_64 by Dart build hooks. Warning: `flutter_tts` still applies the Kotlin Gradle plugin, which a future Flutter version will reject |
| 12 | Windows build | **Pass** after two environment fixes. `flutter build windows --release`, 117 s, produces `sqlite3.dll` next to the executable. See section 4 |

### Search latency, Windows desktop, warm (Experimental)

Five rounds after one warm-up round, limit 20, real packs.

| Query | Scope | Median ms | Max ms |
|---|---|---|---|
| run, house | en | 20, 18 | 50, 46 |
| give | en | 46 | 99 |
| Haus, Zeit | de | 42, 52 | 125, 132 |
| 学习, 你好 | zh | 5, 6 | 23, 23 |
| nhà, xin | vi | 20, 9 | 58, 35 |
| house | any language | 83 | 219 |
| time | any language | 133 | 328 |
| a | any language | 207 | 210 |

Overall p50 45 ms, p95 210 ms. LKP's own targets are p95 100 ms for scoped search; unscoped short queries exceed it.
Consequence: the UI scopes search to a source language by default and debounces any-language queries. Cold first queries
are slower (for example 314 ms for "run" and 636 ms for unscoped "house" right after opening).

LKP's device benchmark (Galaxy Note10+, Android 12, in `reference_client/benchmark/results/`) reports scoped search p95 of
10.7 to 71.6 ms and lookup p95 of 12 to 52 ms; German lookup missed its 50 ms target (51.9 ms).

## 3. Data safety of the experiment (Verified)

The file names and sizes of all 27 files in `packs-2026.12.18` were recorded before and after. No size changed and
no sidecar files appeared. The LKP working tree stayed clean. User database and verification state were written to a
scratch directory under `%TEMP%`.

## 4. Environment findings for Windows builds (Experimental)

1. `flutter_tts` on Windows requires `nuget.exe` on `PATH`. Without it CMake fails with "nuget.exe not found".
   On GitHub's `windows-latest` runner NuGet is preinstalled (to be confirmed in the first CI run); locally,
   download it from `dist.nuget.org`.
2. Building inside `%TEMP%` failed: MSBuild warning MSB8029 and `Permission denied` on an `.obj` file. Build in a normal folder.
3. Copying a project that already contains `windows/flutter/ephemeral` makes `.plugin_symlinks` creation fail (errno 183).
   Exclude `ephemeral` when copying.

## 5. Evaluation of distribution alternatives

| Option | Reproducibility | CI complexity | Version control | Independence | Cost and risk |
|---|---|---|---|---|---|
| **A. Git dependency on tag, `path: packages/lexicon_sdk`** | Good: `pubspec.lock` stores the commit SHA | One `pub get`; clones a 45 MB repo | Tag `sdk-vX.Y.Z` is the version, as LKP already defines | Full: no code copied | Tags are movable in git; the lock file protects us, and CI checks the tag still resolves to the locked SHA. Unlicensed upstream (ADR 0006) |
| B. Hosted packages on pub.dev | Best | Lowest | Pub semver | Full | Seven packages must be published in lockstep, are not removable, and need a license and `publish_to` changes in LKP. Premature at 0.9.0 |
| C. Private hosted pub server | Good | Extra service | Pub semver | Full | Recurring cost and operations. Rejected |
| D. Git submodule or vendored checkout plus path dependency | Good | Submodule checkout | Submodule SHA | Weak: source tree sits inside our repo | Violates "no LKP source in this repository" in spirit |
| E. Local path dependency | Poor: depends on a sibling checkout | Hard in CI | None | Full | Fine for co-development only |

**Recommendation: A**, with E as an uncommitted developer convenience (`pubspec_overrides.yaml`, git-ignored) when
changing LKP and Quick Lookup together. Revisit when LKP has a license and a 1.0.0 release, or when a second consumer
appears. Then option B becomes reasonable.

Rules that follow from A (enforced in CI, see [dependency management](../engineering/dependency-management.md)):

- `pubspec.yaml` lists exactly one LKP dependency: `lexicon_sdk`, with a tag `ref`.
- Quick Lookup code imports only `package:lexicon_sdk/lexicon_sdk.dart`, `licenses.dart` and (tests only) `testing.dart`.
  No import of `lexicon_core`, `lexicon_data`, `drift`, or any LKP internal package.
- A check fails when `pubspec.lock` resolves `lexicon_sdk` to a SHA that the tag no longer points to.
- `lexicon_core` types (`LanguageCode`, `Result`, `Lexeme`, `WordSense`, ...) are part of the SDK's public surface
  because `lexicon_sdk` re-exports them, so using them is allowed.

## 6. Proposed LKP tasks (not done)

Each needs its own task and owner approval. Status on 2026-12-24: L9 (first part, L9a) and L10 are done in SDK 0.10.0 (LKP PR #1, tag `sdk-v0.10.0`); L1 is LKP PR #4 (Apache 2.0), waiting for review; L9b (inflected phrasal verbs such as "looked up" as one token) is open. The others are not implemented. While doing L10, the Vietnamese packs turned out to store combining words as `inflection` forms ("cái" is a form of 919 lexemes); LKP 0.10.0 ignores those forms for Vietnamese (`uninflectedLanguages`), and the import pipeline should stop producing them (proposal L11).

| ID | Proposal | Why | Consequence if not done |
|---|---|---|---|
| L1 | Add a `LICENSE` to LKP (and a `NOTICE` for data) | Public code without a license grants no rights to anyone but the owner | Quick Lookup cannot be licensed openly on top of it; third parties cannot legally build it |
| L2 | Let `openBundledPacks` accept several directories or one catalog per language | Play Asset Delivery returns one folder per asset pack. The documented workaround (merged catalog or `openPacks` per file) loses the bundle verification state | App must build its own verification, or copy packs into one folder (double storage) |
| L3 | Per-language or per-pack lazy verification | First start reads 2.9 GB (28 s desktop, 45 s phone per LKP) | A long first-run screen after every app update that changes `appVersion` |
| L4 | Publish a dataset release (data tag or GitHub release asset) with checksums | The 2026.12.18 packs exist only on the owner's disk | Quick Lookup CI cannot run integration tests against real packs; contributors cannot reproduce |
| L5 | A small, deterministic sample release for consumers (the SDK has `testing.dart` sample releases; confirm they cover multiple languages and audio) | Normal CI must not download 2.9 GB | Mock-heavy tests or slow CI |
| L6 | Relation data (synonyms, antonyms, word families, collocations) in the build | `wordRelation` is 0 in every pack | Phase 02 features have no data |
| L7 | Review contextual ranking (`relevance`) | 6 of 7 samples scored 0 | The "context-aware lookup" promise is weaker than the roadmap text implies |
| L8 | Optional `lexicon_flutter` adapter package (TTS via `flutter_tts`, clip player) | Every Flutter consumer rewrites the same 100 lines | Duplicate code in each app. Low priority |
| L9 | In `lookupToken`, keep the inflected-form candidate when an exact lemma also matches (`looked` -> `look`), and treat inflected phrasal verbs (`looked up`) as one token | Golden sentence 5 of A-03 ("I looked up the word in a dictionary.") misses: the adjective "looked" hides "look" | Tap-to-lookup of past tenses that are also adjectives shows the wrong word first. **L9a done in 0.10.0**; L9b open |
| L10 | Let `search` match inflected forms (`LexemeForm`) | Search finds `child` for "children" only because the app asks the tokenizer for base forms (`LookupGateway._formHits`) | Each app repeats this workaround. **Done in 0.10.0**; the workaround is removed |
| L11 | Import pipeline: do not write Vietnamese words that combine with a lemma as `inflection` LexemeForms | 0.10.0 has to ignore them by language (`uninflectedLanguages`) | Every consumer of `getForms` sees them as inflections |
| L12 | Let `openBundledPacks` run the SQLite work in a background isolate (drift supports it) | On Windows the Dart UI isolate is the window thread; the entry load and history write after each popup hold back window messages for 50 to 400 ms (risk R-29) | Keyboard and mouse wait briefly after each lookup; worse with larger entries |
| L13 | Read access to review history and aggregate statistics: reviews per day, cards by state (new, learning, review), retention, current streak | `ReviewHistory` is written by `submitReview` but nothing can read it, so the app cannot show progress or a streak ([ADR 0007](../decisions/adr-0007-flashcards-fsrs.md)) | Phase 02 statistics, goals and streaks cannot be built without the app keeping a second copy of the history |
| L14 | `endReviewSession`, and `disableFlashcard` (remove a card but keep the saved word) | A started session cannot end; a card cannot be removed on its own | Sessions stay in state `started` forever, so the app does not use them; users cannot stop reviewing one word |
| L15 | Per-user FSRS settings: desired retention, learning steps, maximum interval (the algorithm already takes them) | The builder only offers the default parameters | No "review intensity" setting |
| L16 | `mergeBackup(other)`: deterministic, idempotent merge of two User Databases by `StableId` and `last_modified`, with deletion tombstones | Sync through the user's own cloud folder needs a merge, and only the SDK owns the schema ([ADR 0011](../decisions/adr-0011-sync-preparation.md)) | No cross-device sync without a server |
