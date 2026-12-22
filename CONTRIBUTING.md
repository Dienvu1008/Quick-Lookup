# Contributing

The project is in Phase 00; there is no application code to contribute to yet. These rules apply to documents, tooling and, later, code.

## Ground rules

1. **Quick Lookup consumes LKP only through `lexicon_sdk`.** Do not copy LKP code, import LKP internal packages, or touch the SDK's databases directly ([ADR 0001](docs/decisions/adr-0001-repository-independence.md)).
2. **Never commit** dictionary packs, SQLite files, user data, keystores, certificates, passwords or tokens. `.gitignore` blocks the common cases; check your diff anyway.
3. **Facts need sources.** A claim about a store policy or platform capability states its source and date, or is marked Unverified.
4. **Decisions go in ADRs.** A change that alters architecture, data distribution, CI strategy or licensing needs a new or updated ADR in `docs/decisions/`.

## Workflow

- Work on a branch, open a pull request into `main`, and wait for the `gate` check. Do not push directly to `main` after the initial commit. Do not force-push shared branches.
- Use [Conventional Commits](https://www.conventionalcommits.org): `feat:`, `fix:`, `docs:`, `ci:`, `chore:`, `refactor:`, `test:`, with a scope when useful (`feat(lookup): ...`).
- One coherent change per pull request. Update the documents your change makes wrong.
- Run before pushing: `dart run tool/check_docs_links.dart .` and, for Dart code, `dart format .` and `dart analyze --fatal-infos`.

## Local setup (probe and tools)

Flutter 3.47.2 stable (Dart 3.13.2), Git, and for Windows builds Visual Studio with the C++ workload and `nuget.exe` on `PATH`.
For Android builds, Android SDK platform 36 or newer. To test with real packs set the pack directory yourself; the packs are not in this repository.

## Reporting problems

Use the issue templates. Dictionary content errors belong to the Language Knowledge Platform project, not here.
