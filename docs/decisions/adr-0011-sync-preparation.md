# ADR 0011: Preparing user data for optional synchronization

Status: Proposed (no server is chosen; nothing is provisioned). Date: 2026-12-30. Phase 04.

## Problem

Phase 04 lists optional cross-device sync. The owner has not chosen a server, an account system or a budget, and offline use must stay complete without any of them. What can be prepared now without committing to a provider?

## What already holds

| Need | Status |
|---|---|
| Stable record ids | The SDK gives every saved item, collection, flashcard and review history row a `StableId`; the app never invents its own |
| Change tracking | Every SDK user table carries `last_modified` |
| Versioned data | The User Database has a schema version; `restoreBackup` migrates older ones and refuses newer ones |
| Idempotent events | The review journal is keyed by the SDK's review history id (ADR 0008) |
| Export and import | Backup format 2 (whole data), CSV word list (by `sense_id`, merge without deleting) |

## Options for a later decision

| Option | Cost | Privacy | Conflicts | Offline | Notes |
|---|---|---|---|---|---|
| A. File sync through the user's own cloud folder (OneDrive, Google Drive): the app writes and merges a backup file there | None for the project | Data stays in the user's account | Merge by record id and `last_modified`, journal by event id | Full | No server, no account; needs a merge function in the SDK (proposal L16) |
| B. Self-hosted or managed database (Supabase, Firebase) with accounts | Recurring | Data on a third-party server; privacy policy and Data safety change | Per-record last-writer-wins or CRDT | Full with a local queue | Largest effort and running cost |
| C. Peer-to-peer on the local network | None | Local | Same merge as A | Full | Both devices must be on together; weak for a phone and a PC |

## Recommendation

Option A first: it adds no server, no account and no cost, and the merge it needs (by `StableId` and `last_modified`, tombstones for deletions) is the same core any later server sync needs. That merge belongs in the SDK's learning engine, next to the schema it owns, so it is LKP proposal **L16: `mergeBackup(other)`, deterministic and idempotent, with deletion tombstones**. The app side then is a folder picker and a "sync now" action.

## Decided now

- No sync code in the app until L16 exists; the app keeps using SDK ids and never copies records under new ids.
- No provider, account or infrastructure is created.
