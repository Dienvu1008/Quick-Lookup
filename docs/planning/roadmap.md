# Roadmap

Current status of each phase, with evidence: [project status](../PROJECT_STATUS.md).

Phases are ordered by evidence and dependency, not by calendar. Dates are deliberately absent until the spikes in Phase 01 give real effort numbers.
Phases 02 to 04 are options. Each is confirmed or changed by usage data from the previous release.

```text
Phase 00 Discovery ─▶ Phase 01 Universal Dictionary ─▶ STORE RELEASE 1.0 ─▶ Phase 02 ─▶ Phase 03 ─▶ Phase 04
 (this repo, now)      spikes → build → harden            Play + Store      Vocabulary  Companion   Ecosystem
```

## Phase 00: Discovery and architecture planning (current)

- **Entry:** assignment accepted.
- **Deliverables:** this documentation set, the SDK consumer probe, the public repository, CI design, ADRs 0001 to 0006.
- **Acceptance:** the 17 criteria of the assignment (tracked in [phase-00 discovery](phase-00-discovery.md) and the final report).
- **Exit:** owner approves the documents and answers the blocking open questions in [open-questions](../open-questions.md) (OQ-1 license, OQ-2 audience and languages, OQ-3 app id).

## Phase 01: Universal Dictionary (highest priority)

- **Entry:** Phase 00 exit, plus a decision on LKP tasks L1 (license), L2 (multi-directory open) and L4 (dataset release publishing), or an accepted workaround for each.
- **Deliverables:** the scope in [Phase 01](../product/phase-01-universal-dictionary.md), built in the steps of the [implementation plan](phase-01-implementation-plan.md); store listings and submission.
- **Dependencies:** SDK `sdk-v1.0.0` (or `0.9.x` with a documented exception), the dataset release `2026.12.18`, a Play Console account with a closed test of at least 12 testers for 14 days (Verified requirement for new personal accounts), and a Partner Center account.
- **Risks:** Windows popup behavior in Flutter, Play Asset Delivery with SQLite packs, closed-test recruitment, store review cycles ([risk register](../risks-and-limitations.md)).
- **Acceptance:** A-01 to A-16 and the four-stage definition of done.
- **Release gate:** Android and Windows publish together if possible. If one store is blocked, the other ships; do not wait.

## Phase 02: Vocabulary Intelligence (after the first release)

- **Scope:** flashcards, FSRS review (the SDK includes SM-2 and FSRS algorithms and review sessions), daily review, vocabulary mastery, learning statistics, smart groups, word families, collocations, phrasebook, personalized exercises.
- **Reuse:** `learning_engine` through `sdk.learning` (enableFlashcard, due cards, review sessions, `submitReview`). No new SRS code in the app.
- **Blocking dependencies:** word relation data does not exist in dataset 2026.12.18 (`wordRelation = 0`), so word families, collocations and synonym groups need a new LKP dataset release (task L6). Sync groundwork ([synchronization strategy](../architecture/synchronization-strategy.md)).
- **Entry:** release 1.0 live for long enough to see which Phase 01 features are used; at least one measured retention or usage signal gathered without analytics SDKs (store statistics, opt-in feedback).
- **Acceptance (draft):** a user can review due cards offline; schedule survives restart, update and backup/restore; statistics are computed locally.

## Phase 03: Language Companion

- **Scope:** reading mode, OCR lookup, subtitle learning, sentence translation, grammar explanation, contextual AI assistant, pronunciation assessment, speaking practice, shadowing.
- **Reuse:** SDK speech and AI interfaces. The SDK has interfaces only; providers must be built, with explicit consent screens and clear "AI-generated" labeling. AI never replaces dictionary data.
- **Dependencies:** a decision on AI and speech providers with cost, privacy and offline implications (on-device versus cloud), improved contextual ranking (task L7), OCR engine choice per platform.
- **Acceptance (draft):** every cloud feature is off by default and names the provider and data sent; every AI answer is labeled and links back to dictionary entries.

## Phase 04: Language Ecosystem

- **Scope:** knowledge graph, advanced exploration, additional languages (French, Japanese, Korean and others) through new Dataset Releases, browser extensions, cross-device sync, public SDK and API integrations, deeper LifeFlow integration.
- **Dependencies:** language strategies in LKP per new language, a hosting decision for large packs on Windows (OQ-7), a sync backend decision (compare cost and privacy first), a stable SDK 1.x.
- **Acceptance (draft):** a new language can be added without app code changes beyond UI strings; sync passes conflict and offline tests.

## Cross-cutting tracks

| Track | Plan |
|---|---|
| SDK upgrades | Upgrade PRs per LKP tag, with the integration suite as gate |
| Dataset releases | Independent cadence; compatibility table per app version |
| Security and dependencies | Dependabot weekly grouped, monthly review of pinned SDK tag |
| Documentation | ADR for each decision that changes the architecture; changelog per release |

## What is explicitly not promised

Dates, a fixed Phase 02 to 04 feature list, languages beyond en, vi, de, zh, iOS and macOS, a hosted backend, paid features.
