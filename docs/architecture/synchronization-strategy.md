# Synchronization strategy (investigation only; not in Phase 01)

Goal: look up and save on Windows, see the same collections on Android, review there, and return. No account is required for dictionary use.

## 1. Facts about the data that make sync tractable

- Dictionary data is identical on both devices (same Dataset Release). Only user data needs to move: saved items, collections, tags, notes, history, and later review state.
- Records use stable ids (`StableId`), and saved items point at dataset records by id with a snapshot. Orphaning after a release change is already handled by the SDK.
- The SDK exposes `exportBackup` and `restoreBackup`. They are whole-database operations and are the Phase 01 portability path, not a merge.
- The SDK has no change log or tombstone API today. Real sync needs one, or an LKP task to add it.

## 2. Options

| Option | Privacy | Cost and operations | Conflict handling | Fit |
|---|---|---|---|---|
| A. Manual backup and restore files (Phase 01) | Best: user moves a file | None | Last restore wins; user chooses | Ships now |
| B. File sync through the user's own folder (OneDrive, Google Drive, Syncthing) | User-controlled; encrypt the file | None for us; user sets it up | Same file, last writer wins. Risky with SQLite | Cheap Phase 02 option if done as exported snapshots, never the live database |
| C. Platform backup (Android Auto Backup, Windows none) | Google-managed, cloud | None | Restore-time only | Add for Android with `allowBackup` rules that exclude packs; useful, but not cross-device sync |
| D. Own sync service (Postgres or object storage + API) | Needs end-to-end encryption | Recurring cost, operations, GDPR duties, abuse handling | Full control | Not justified before usage evidence |
| E. Third-party backend-as-a-service (Firebase, Supabase) | Provider holds data unless E2EE | Free tiers then metered cost; vendor lock-in | Provider-specific | Compare only if demand is proven |
| F. Peer-to-peer or local-network sync | Data stays on devices | None | Needs CRDT-like merge | Interesting later; complex |

## 3. Design principles for when sync is built

1. **Local-first.** The local User Database is the source of truth. Sync is an optional layer that can be off forever.
2. **Operation log, not database copy.** Each change (save, remove, add to collection, set note, tag, record history, delete) becomes an immutable operation with a device id, a hybrid logical clock, the stable ids involved and a payload. Devices exchange operations and apply them idempotently.
3. **Deterministic merge.** Sets (collections membership, tags) use add-wins or remove-wins with tombstones kept for a retention window. Scalars (notes) use last-writer-wins by clock, with the loser kept in the history of the item to avoid silent loss. History entries are append-only and merged by union.
4. **Deletion.** Tombstones carry the stable id and clock; they are purged only after all known devices acknowledged or after a long retention.
5. **Dataset compatibility.** Operations refer to `StableId`s. A device on an older Dataset Release can apply operations about records it lacks by creating orphaned items with the snapshot included in the operation.
6. **Encryption.** Operations are encrypted on the device with a key derived from a user passphrase or a device-held key shared by QR code. The server (if any) sees only ciphertext and sizes.
7. **Offline queue.** Operations persist locally until acknowledged. Retries use backoff. Nothing blocks the UI.
8. **Consent.** Sync is an explicit opt-in screen that states what leaves the device and where it goes. Dictionary use never requires it.

## 4. Recommendation

- Phase 01: Option A plus Android Auto Backup of the User Database only (C), with packs excluded.
- Phase 02: prepare the data layer: ask LKP for an operation log or per-record `updatedAt` and tombstones (new LKP task), and implement exported-snapshot sync through a user-chosen cloud folder (B) behind a setting.
- Phase 04: decide between an own service (D) and a provider (E) after measuring how many users want sync. Compare recurring cost per active user, privacy posture (E2EE), and operational load before choosing. No backend is selected now, and no paid infrastructure is introduced.

## 5. Risks

SQLite files in synced folders corrupt when two devices write; never sync the live database file. Clock skew breaks last-writer-wins; use hybrid logical clocks. Unbounded tombstones grow storage; define retention.
