# ADR 0005: Layered, path-filtered CI with real-pack checks outside the pull request path

Status: Proposed (Phase 00). Date: 2026-12-22. Detail: [CI/CD strategy](../engineering/ci-cd-strategy.md).

## Problem
Keep quality high without paying for every build on every change. LKP's CI runs the full suite plus five platform builds on each push and pull
request (about 4 + 5 minutes of wall time in parallel, about 25 job-minutes per run, measured).

## Alternatives
| Option | For | Against |
|---|---|---|
| A. One big workflow for every change (LKP's approach) | Simple, nothing escapes | About 25 job-minutes per run, including builds for docs-only edits |
| B. Layered: PR fast checks, main integration builds, nightly real-pack checks, release pipeline | Fast feedback, real data tested where it matters | More workflow files; path filters need care so required checks still report |
| C. Self-hosted runner with real packs | Real packs on every run | Machine to maintain; public-repo security risk. Rejected |

## Decision
B. Four layers.

| Layer | Trigger | Content |
|---|---|---|
| `pr` | pull request | format, `pub get`, `dart analyze --fatal-infos`, boundary and license checks, unit and widget tests on sample packs. A native-build compile check runs only when `android/**`, `windows/**` or `pubspec.*` changed |
| `main` | push to `main` | Android release build (unsigned) and Windows release build in parallel, plus integration tests on sample packs |
| `nightly` | schedule, skipped when `main` has no new commit in 24 h | full test suite, SDK tag drift check, dependency audit |
| `release` | version tag, manual approval | full tests, real-pack verification, signed AAB and MSIX, license and dataset checks |

Rules:
- Required checks are single gate jobs that always report, so path filters cannot leave a required check pending.
- Concurrency cancels obsolete PR runs. Release runs never cancel.
- Normal CI uses the sample packs from the SDK's `testing.dart`. Real packs (2.94 GB) are used only in the release layer. GitHub-hosted runners cannot read the owner's disk, so until LKP publishes a dataset release (task L4)
  the real-pack check is a script the owner runs locally, and its output is attached to the release.
- Signing secrets are available only to the `release` environment, protected by required reviewers.
## Consequences
- Estimated PR wall time 5 to 7 minutes with warm caches; budget is derived from measured LKP numbers and re-measured after the first Quick Lookup runs.

## Revisit when
Measured PR time exceeds the budget in the CI document, or the owner provides a published dataset release (then nightly real-pack jobs become possible).
