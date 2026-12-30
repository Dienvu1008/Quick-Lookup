# Documentation index

Status of every document: **Draft for owner approval** (Phase 00), dated 2026-12-22.
Labels used: Verified (observed or read from an official source, with the source cited), Experimental (measured once on one machine),
Recommendation, Open (needs a decision or a spike).

[Project status](PROJECT_STATUS.md): what is implemented, tested and verified, with evidence.

## Product

- [Product vision](product/product-vision.md)
- [Product requirements, personas and use cases](product/product-requirements.md)
- [Phase 01: Universal Dictionary](product/phase-01-universal-dictionary.md)

## Architecture

- [System architecture and modules](architecture/system-architecture.md)
- [Domain model](architecture/domain-model.md)
- [SDK integration (experiment and decision)](architecture/sdk-integration.md)
- [Dataset distribution](architecture/dataset-distribution.md)
- [Platform integration (Windows, Android, browser)](architecture/platform-integration.md)
- [Synchronization strategy](architecture/synchronization-strategy.md)

## Planning

- [Phase 00 discovery record](planning/phase-00-discovery.md)
- [Roadmap, Phases 01 to 04](planning/roadmap.md)
- [Phase 01 implementation plan](planning/phase-01-implementation-plan.md)
- [Spikes S3 and S7: Play Asset Delivery and audio on Android](spikes/s3-s7-android.md)
- [Spike S1: Windows popup lookup window](spikes/s1-windows-popup.md)
- [Spike S5: full-trust MSIX, WACK and WindowsApps install](spikes/s5-msix.md)
- [Spike S6: Android intake (selection menu, share, deep link, tile)](spikes/s6-android-intake.md)
- [Phase 01 step 2: dataset delivery on Android (device record)](verification/phase-01-step-2-android.md)

## Engineering

- [Testing strategy](engineering/testing-strategy.md)
- [CI/CD strategy](engineering/ci-cd-strategy.md)
- [Dependency management and GitHub settings](engineering/dependency-management.md)
- [Performance requirements](engineering/performance-requirements.md)
- [Privacy and security](engineering/privacy-and-security.md)
- [Release process](engineering/release-process.md)

## Distribution

- [Google Play readiness](distribution/google-play-readiness.md)
- [Microsoft Store readiness](distribution/microsoft-store-readiness.md)
- [Microsoft Store identity and certification notes](distribution/microsoft-store-certification-notes.md)
- [Licensing and attribution](distribution/licensing-and-attribution.md)

## Decisions

- [ADR 0001 Repository independence](decisions/adr-0001-repository-independence.md)
- [ADR 0002 SDK consumption](decisions/adr-0002-sdk-consumption.md)
- [ADR 0003 Application architecture](decisions/adr-0003-application-architecture.md)
- [ADR 0004 Dataset distribution](decisions/adr-0004-dataset-distribution.md)
- [ADR 0005 CI/CD strategy](decisions/adr-0005-ci-cd-strategy.md)
- [ADR 0006 License](decisions/adr-0006-license.md)

## Cross-cutting

- [Risks and limitations](risks-and-limitations.md)
- [Open questions](open-questions.md)
- [Research sources](research-sources.md)

## Deviations from the suggested document structure

To avoid empty or duplicate files: personas and use cases are inside the requirements document; module descriptions are inside the system
architecture; Phases 02 to 04 are sections of the roadmap until they are close enough to plan separately; ADR 0006 (license) was added.
`LICENSE` is intentionally absent until the owner decides ([ADR 0006](decisions/adr-0006-license.md)). `CHANGELOG.md` and `CONTRIBUTING.md` are at the repository root.
