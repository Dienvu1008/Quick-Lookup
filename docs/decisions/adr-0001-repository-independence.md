# ADR 0001: Quick Lookup is an independent repository that consumes LKP through its SDK

Status: Proposed (Phase 00). Date: 2026-12-22.

## Problem
Quick Lookup needs LKP's dictionary data, search, lookup and learning logic. Where does the product code live,
and how strongly is it coupled to LKP?

## Alternatives
| Option | For | Against |
|---|---|---|
| A. Separate repository, depends on `lexicon_sdk` only | Clear ownership; LKP stays reusable by other apps; product release cadence is independent; matches LKP's own design ("`lexicon_sdk` is the only package a Consuming_App depends on") | Two repositories to keep in step; cross-repo changes need two PRs |
| B. New package inside the LKP workspace | Easiest co-development; one CI | Couples app store releases to LKP; app secrets and signing live next to the platform; contradicts the stated product strategy |
| C. Fork LKP packages into the app | No cross-repo friction | Duplicates Search, Lookup and Learning engines; divergence; explicitly forbidden |

## Decision
Option A. Repository `Dienvu1008/Quick-Lookup`, public. The only LKP dependency is `lexicon_sdk`
(see [ADR 0002](adr-0002-sdk-consumption.md)).

Boundaries Quick Lookup must keep:
- No LKP source code copied in. No direct use of Drift, SQL, table names or database files.
- No writes to Knowledge Database content. User content goes through `sdk.learning` and `sdk.userDictionary`.
- No second dictionary data model. UI models may wrap SDK types, but must not redefine lexical entities
  (see [domain model](../architecture/domain-model.md)).

## Consequences
- LKP gaps are handled as separate LKP tasks, proposed in [SDK integration](../architecture/sdk-integration.md#6-proposed-lkp-tasks-not-done).
- A workaround in Quick Lookup is allowed only when it is small, labeled, and tracked against an LKP task.

## Assumptions
The owner remains the maintainer of both repositories for Phase 01.

## Revisit when
A second application needs the same adapter code (then consider an LKP-side `lexicon_flutter` package), or LKP
publishes hosted packages (then change only the dependency declaration).
