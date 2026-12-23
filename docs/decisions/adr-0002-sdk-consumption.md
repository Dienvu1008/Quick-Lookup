# ADR 0002: Consume `lexicon_sdk` through a git dependency on a release tag

Status: Proposed (Phase 00). Date: 2026-12-22. Evidence: [SDK integration](../architecture/sdk-integration.md).

## Problem
LKP is a Dart pub workspace whose packages use `resolution: workspace` and relative path dependencies, and its
SDK document leaves the external integration method to be verified. How does an external Flutter app depend on the SDK reproducibly?

## Alternatives
See the comparison table in [SDK integration, section 5](../architecture/sdk-integration.md#5-evaluation-of-distribution-alternatives):
git dependency (A), hosted pub.dev packages (B), private pub server (C), submodule or vendoring (D), local path (E).

## Decision
**A.** `pubspec.yaml`:

```yaml
dependencies:
  lexicon_sdk:
    git:
      url: https://github.com/Dienvu1008/Language-Knowledge-Platform.git
      ref: sdk-v0.9.0
      path: packages/lexicon_sdk
```

It was tested with `flutter pub get`, `dart analyze`, real-pack runtime tests, an Android release APK and a Windows release build,
with no change to LKP.

Operating rules:
1. Upgrades change only `ref` (to a new `sdk-v*` tag) in a dedicated PR with the SDK changelog entry linked.
2. `pubspec.lock` is committed and records the resolved commit. CI fails when the tag no longer resolves to that commit.
3. Developers co-editing LKP use an uncommitted `pubspec_overrides.yaml` with a local `path:` override.
4. Only `lexicon_sdk` is declared. Imports of other LKP packages fail the boundary check.
5. Before 1.0.0, MINOR SDK bumps may break the API (LKP semver rule 2). Upgrade PRs must run the SDK integration tests.

## Consequences
- Dependabot does not understand git tag refs for `pub`; SDK upgrades are manual (a scheduled workflow that opens an
  issue when a newer `sdk-v*` tag exists is planned in [CI/CD](../engineering/ci-cd-strategy.md)).
- Every CI job that runs `pub get` clones LKP (about 45 MB). The pub cache is cached by commit SHA.
- Anyone building the app needs read access to LKP. It is public today, which is why the missing LKP license
  ([ADR 0006](adr-0006-license.md)) is a blocker for outside contributors.

## Assumptions
Tags `sdk-v*` are immutable in practice (LKP policy: tag on the changelog commit). The 0.9.0 to 1.0.0 move is expected at the first app release.

## Revisit when
LKP adds a license and 1.0.0, a second consumer appears, `pub get` time or clone size becomes a CI problem, or LKP publishes to pub.dev.
