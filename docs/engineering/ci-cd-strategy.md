# CI/CD strategy

Decision record: [ADR 0005](../decisions/adr-0005-ci-cd-strategy.md). Goal: strong quality gates with the least wasted execution time.

## 1. Evidence from LKP

Measured from the GitHub API on the last eight successful LKP runs ([discovery record](../planning/phase-00-discovery.md#measured-lkp-ci-durations-verified-github-api-last-8-successful-runs)):

- `full-suite` takes 205 to 369 s (about 240 s typical). The five platform builds take 76 to 364 s each. One run costs about 1,300 job-seconds (about 22 job-minutes) and runs on every push and pull request, including documentation-only changes.
- LKP's own lessons worth keeping: one required gate job (`phase-gate`), a repository ruleset requiring it, `flutter-action` caching, `--fatal-infos` analysis, a layering check as code.
- What Quick Lookup changes: two platforms instead of five, builds only when code or build inputs change, builds on `main` rather than on every pull-request push, real data only where it earns its cost.

## 2. Cost facts (Verified, GitHub Docs, 2026-12-22)

Standard GitHub-hosted runners are free for public repositories. Cache storage is 10 GB per repository. Dependabot runs are free.
Time budgets therefore protect developer feedback time, not money. If the repository ever becomes private, Windows minutes cost 5 times Linux minutes and macOS more, and these budgets become cost limits.

## 3. Layers and jobs

Workflow file today: [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) (documentation and probe). Application jobs arrive in Phase 01 step 1.
Times for planned jobs are **estimates** from the LKP measurements and from local builds (Android release 204 s and Windows release 117 s on the development machine); they will be replaced by measured values after the first runs.

| Job | Checks | Runs when | Why | Blocks merge | Est. time | Optimization |
|---|---|---|---|---|---|---|
| `changes` | Classifies changed files (code, docs) | every run | Lets heavy jobs skip safely | via `gate` | 10 s | Shell `git diff`, no third-party action |
| `docs-links` | Relative links and anchors in Markdown resolve | docs or workflow files changed | Documentation stays consistent | Yes | 20 s | Dart script without packages |
| `sdk-probe` (now) → `static` (Phase 01) | `pub get`, `dart format --set-exit-if-changed`, `dart analyze --fatal-infos`, boundary check, SDK tag pin check, license check | code changed | Fast PR feedback | Yes | 1.5 to 3 min | Flutter and pub caches keyed by `pubspec.lock`; analyze before tests |
| `unit-widget` (Phase 01) | Unit, property and widget tests on sample packs from `lexicon_sdk/testing.dart` | code changed | Behavior | Yes | 2 to 4 min | `flutter test --coverage` once; shard by directory if over budget; no duplicate runs between PR and `main` of the same SHA |
| `native-compile` (Phase 01) | `flutter build apk --debug` or Windows debug compile | only `android/**`, `windows/**`, `pubspec.*` changed | Catches native build breaks without paying every PR | Yes (when it runs) | 3 to 5 min | Gradle and CMake caches; one platform per path |
| `build-android` | Release APK/AAB (unsigned), size report | push to `main`, release | Integration quality on the real artifact | Required on `main` | 4 to 5 min | Gradle cache; `--split-per-abi` size check |
| `build-windows` | Release build and MSIX (unsigned) | push to `main`, release | Same for Windows | Required on `main` | 3 to 4 min | `windows-latest`; NuGet present (confirm); build outside temp |
| `integration-sample` | `integration_test` on Windows desktop with sample packs; Android emulator test only nightly | `main` | Protects SDK interactions end to end | Required on `main` | 3 to 5 min | Windows runner reuse of the `build-windows` build |
| `nightly` | Full suite, emulator tests, SDK tag drift, dependency audit (`dart pub outdated`, license list) | schedule, skipped when `main` unchanged in 24 h | Expensive but valuable breadth | No, opens an issue | 15 to 25 min | `if` guard on last commit time |
| `release` | Full suite, real-pack verification, signed AAB and MSIX, license and dataset checks, version consistency | version tag, manual approval in `release` environment | Ship gate | Yes | 25 to 40 min | Dataset cached by release id, never downloaded on normal CI |
| `gate` | Aggregates the above; always reports | every run | One stable required check despite path filters | **The required check** | 5 s | none |

### First measured Quick Lookup run

Run 50966768667 on the Phase 00 pull request (2026-12-22, ubuntu-latest, Flutter 3.47.2): `changes` 4 s, `docs-links` 16 s, `sdk-probe` 66 s (clones LKP at the tag, `pub get`, analyze, pin check), `gate` 3 s. Wall time about 1.5 minutes. This also shows that the git dependency resolves on a clean Linux runner without extra setup.

### First application run (PR #7, 2026-12-23)

`changes` 8 s, `docs-links` 6 s, `static` 54 s, `test` 55 s (16 tests, real SDK on sample packs), `native-compile` 238 s (ran because the PR adds `android/` and `windows/`), `gate` 5 s. Wall time about 4.3 minutes, set by `native-compile`; a PR without native changes would take about 1.5 minutes. The `build` matrix runs only on `main`.

### Budgets (to be re-baselined after the first ten runs)

| Metric | Budget |
|---|---|
| PR wall time, warm caches | 8 min p90 |
| `main` wall time | 15 min p90 |
| Release pipeline | 45 min |
| Docs-only PR | under 1 min |

## 4. Optimization techniques and their guardrails

| Technique | Use | Guardrail |
|---|---|---|
| Dependency and SDK caching | `subosito/flutter-action` with `cache: true`; pub cache keyed by `pubspec.lock` hash | Cache never holds signing keys or packs |
| Path filtering | The `changes` job, not workflow-level `paths:` | Workflow-level filters leave required checks pending; the `gate` job always runs |
| Concurrency | Cancel obsolete PR runs only | `main` and release runs never cancel |
| No duplicate tests | Tests run once per commit; the `main` run reuses nothing from the PR run but runs only what the PR did not (builds, integration) | A weekly full run on `main` is covered by nightly |
| Parallel jobs | Android and Windows builds in parallel | Matrix only where steps are identical |
| Selective tests | Not used at first: pull requests run the full unit and widget suites while they stay under budget | Test impact analysis is introduced only if the budget is exceeded, and always with a full run nightly |
| Reusable workflows | Introduced when two workflows share more than about 20 duplicate lines (likely `build-*` shared by `main` and `release`) | Not before |

## 5. What must never be skipped

SDK integration tests (sample packs through the real SDK), dataset loading and integrity tests, user-data persistence and migration tests, the boundary check, and the license/attribution check run on every code change. They are the tests that protect the contract with LKP.
Mocks of the dictionary are avoided; the real SDK opens real small SQLite packs.

## 6. Real-pack and performance verification

- Normal CI never downloads the 2.94 GB dataset. Sample packs come from `lexicon_sdk/testing.dart` (LKP task L5 confirms they cover several languages, audio and multiword cases).
- Real packs are used in `release` and in a manually triggered local script on the owner's machine until LKP publishes a dataset release (task L4). The script runs the golden lists (A-02, A-03), the pack integrity test (A-08, A-09), and the benchmark.
- Performance is gated by **ratio against a stored baseline from the same runner type**, with a tolerance band (for example fail at +30 % median over three runs), and is reported, not blocking, on shared runners. Absolute targets are checked on the reference devices at release.

## 7. Security and secrets

- Workflow `permissions: contents: read` by default; elevated permissions per job only.
- Actions pinned by tag now; pin by commit SHA before the first release (Dependabot can update SHA pins).
- Signing keys, keystore passwords, Play service-account credentials live only in the GitHub `release` environment with required reviewers. Pull requests from forks never see secrets; `pull_request_target` is not used.
- Android upload key and Windows signing: see [release process](release-process.md). Microsoft Store re-signs MSIX packages (Verified), so a CA certificate is not needed for the Store build; it is needed only for a direct-download build.
- `secret scanning` and push protection are on for public repositories (Verified: free).

## 8. Version and release metadata validation

A release job fails unless: `pubspec.yaml` version equals the tag; the Android `versionCode` is greater than the last release; the MSIX version has `.0` as the fourth part; `docs/compatibility.md` lists the SDK tag and dataset release; the `CHANGELOG.md` has an entry; the shipped `catalog.json` hash matches the recorded one.

## 9. Planned automation not yet built

- A scheduled workflow that opens an issue when LKP has a newer `sdk-v*` tag than the pinned one (Dependabot cannot do this for git refs).
- A size-budget check for the APK/AAB and MSIX without packs.
