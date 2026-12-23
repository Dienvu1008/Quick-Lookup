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

**Phase 00 (discovery and architecture planning).** No application code exists yet. This repository currently holds the
planning documents, the architecture decisions, a verified SDK consumption experiment, and the CI foundation.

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
docs/            planning, architecture, engineering, distribution and decision documents
experiments/     verified experiments (SDK consumer probe); not the product
tool/            small CI helper scripts (link check, SDK pin check)
.github/         workflows, Dependabot, issue and pull request templates
```

Dictionary packs (about 2.94 GB) are **not** stored here. They are an external data source with their own versioning.

## Working on the repository

```powershell
dart run tool/check_docs_links.dart .                      # documentation links
cd experiments/sdk-consumer-probe; flutter pub get; dart analyze --fatal-infos
```

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

No license has been granted yet, so all rights are reserved until a `LICENSE` file is added.
The recommendation, and the dependency on LKP gaining a license first, are in
[ADR 0006](docs/decisions/adr-0006-license.md). Dictionary data is separate: CC BY-SA 4.0 with per-source
attribution ([licensing and attribution](docs/distribution/licensing-and-attribution.md)).
