# Quick Lookup

Universal multilingual dictionary and language companion for Android and Windows.
**Understand. Remember. Communicate.**

Quick Lookup answers "what does this word mean?" where the user meets it: select text in any app, press a
shortcut (Windows) or share it (Android), and get a compact dictionary entry, offline, with no account.
It is a separate product built on the
[Language Knowledge Platform](https://github.com/Dienvu1008/Language-Knowledge-Platform) (LKP). It uses LKP only through the
public `lexicon_sdk` package and does not copy or re-implement LKP code.

First release scope (Phase 01): English, Vietnamese, German and Chinese dictionary lookup, interactive lookup in text,
pronunciation, saved words, collections and history, credits, on Google Play and the Microsoft Store.

## Status

**Phase 01, step 1 (project foundation).** The Flutter application (Android and Windows) opens the dictionary packs through
`lexicon_sdk` and shows their status. Search, lookup and system-wide integration follow in the next steps of the
[Phase 01 plan](docs/planning/phase-01-implementation-plan.md). Phase 00 documents, ADRs and spike results are in `docs/`.

Start with [docs/README.md](docs/README.md). Key documents:

| Question | Read |
|---|---|
| What are we building and why? | [Product vision](docs/product/product-vision.md), [Requirements](docs/product/product-requirements.md) |
| What ships first? | [Phase 01](docs/product/phase-01-universal-dictionary.md), [Roadmap](docs/planning/roadmap.md) |
| Can we consume the LKP SDK from outside LKP? | [SDK integration](docs/architecture/sdk-integration.md): yes, with a git dependency on a tag (tested) |
| How is it built? | [System architecture](docs/architecture/system-architecture.md), [ADRs](docs/decisions/) |
| What is blocked or risky? | [Risks](docs/risks-and-limitations.md), [Open questions](docs/open-questions.md) |

## Repository layout

```text
lib/             the application (core/ holds the SDK gateway; features/ the screens)
test/            unit and widget tests; they run the real SDK on small sample packs
android/, windows/  platform runners
docs/            planning, architecture, engineering, distribution and decision documents
experiments/     verified experiments (SDK consumer probe); not the product
tool/            CI helper scripts (LKP boundary check, SDK pin check, link check)
.github/         workflows, Dependabot, issue and pull request templates
```

Dictionary packs (about 2.94 GB) are **not** stored here. They are an external data source with their own versioning.

## Working on the repository

```powershell
flutter pub get
flutter test
dart analyze --fatal-infos
dart run tool/check_boundaries.dart .
# run against real packs (never committed):
flutter run -d windows --dart-define=QL_PACK_DIR=C:\path\to\packs-2026.12.18
```

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Source code: [Apache License 2.0](LICENSE) ([ADR 0006](docs/decisions/adr-0006-license.md)). The LKP SDK this app depends on
does not declare a license yet. Dictionary data is separate and not in this repository: CC BY-SA 4.0 with per-source
attribution ([licensing and attribution](docs/distribution/licensing-and-attribution.md), [NOTICE](NOTICE)).
