# Dependency management and GitHub repository settings

## 1. Dependency policy

| Kind | Rule |
|---|---|
| LKP | One dependency, `lexicon_sdk`, git ref `sdk-vX.Y.Z`, upgraded manually in a dedicated PR ([ADR 0002](../decisions/adr-0002-sdk-consumption.md)) |
| Packages from pub.dev | Caret ranges; `pubspec.lock` committed for the app. New packages need: maintained within the last 12 months, permissive license, no unnecessary permissions, native code reviewed for Android manifest and Windows capability impact |
| GitHub Actions | Pinned by tag now, by SHA before release |
| Native Android and Windows | Gradle and NuGet/CMake pins reviewed with the Flutter upgrade |

The boundary checks (`tool/check_sdk_pin.dart`, import check planned in Phase 01 step 1) run in CI.

## 2. Dependabot (Verified against GitHub Docs, 2026-12-22)

- Supported ecosystems include `github-actions` and `pub` (Dart, "maintained by the Dart community"). Dependabot runs are free of runner charges.
- Configuration is [`.github/dependabot.yml`](../../.github/dependabot.yml): weekly (Monday, 03:00 and 03:30 Asia/Ho_Chi_Minh), minor and patch updates **grouped** into one pull request per ecosystem, major updates ignored by Dependabot so that they are done by hand, `lexicon_sdk` ignored because it is a git tag dependency.
- Security updates are a separate mechanism and ignore the schedule and the `ignore` list for the same package only when enabled. They must be enabled in repository settings (below).
- **Never auto-merge.** A green CI run proves the build and tests pass, not that a dependency is safe or behaves the same. Each grouped PR is read for changelog entries that mention native code, permissions, license changes or minimum SDK changes.
- Because the application does not exist yet, the `pub` entry watches the probe project. Change `directory` to `/` in Phase 01 step 1.
- Unknown: how Dependabot reacts to the probe's git dependency. The `ignore` entry is a precaution. Check the Dependabot log after the first run on `main`, since a `dependabot.yml` is read only from the default branch.

## 3. Repository settings to configure

Applied with `gh api` on 2026-12-22 unless the status says otherwise.

| Setting | Value | How | Status |
|---|---|---|---|
| Visibility | Public | created with `gh repo create --public` | Done |
| Dependabot alerts and security updates | On | `PUT /vulnerability-alerts`, `PUT /automated-security-fixes` | Done 2026-12-22 (security updates status: enabled) |
| Secret scanning and push protection | On (free for public repositories, Verified) | Settings → Advanced Security | Done: both reported `enabled` by the API |
| Code scanning (CodeQL) | Evaluate. CodeQL has no Dart support (confirm on its supported-languages page). It could cover the Kotlin and C++ native modules once they exist | Add `codeql.yml` when native code lands | Deferred |
| Dependency review action on PRs | Add when the app has a lockfile; it flags new vulnerable or disallowed-license packages | `actions/dependency-review-action` | Deferred to Phase 01 step 1 |
| Ruleset for `main` | Require pull request (0 approvals), require status check `gate`, block force push and deletion. Not requiring code-owner review while there is one maintainer (the author cannot approve their own pull request). Repository admins may bypass only through a pull request. Definition: [`docs/settings/main-ruleset.json`](../settings/main-ruleset.json) | `gh api -X POST repos/.../rulesets` (LKP's ruleset was the template) | Done: ruleset id 30185726, active, after the first CI run proved the check name `gate` |
| Auto-merge | Off | default | Keep off |
| Delete branch on merge | On | `PATCH /repos/...` | Done |
| Private vulnerability reporting | On, plus `SECURITY.md` | Settings → Security | Done: `SECURITY.md` added and the setting reports `enabled` |
| Actions permissions | Read-only default token; allow only GitHub-owned and verified actions | Settings → Actions | To do |

## 4. License checks

A script lists the licenses of all resolved pub packages (from `pubspec.lock` and each package's LICENSE file via `flutter pub deps` plus the pub cache) and fails on an allowlist violation (allowed: BSD-2/3, MIT, Apache-2.0, ISC, Zlib, MPL-2.0, and others the owner approves). The same list feeds the open-source licenses page inside the app (Flutter's `LicenseRegistry` covers Dart packages automatically) and the store disclosures.
