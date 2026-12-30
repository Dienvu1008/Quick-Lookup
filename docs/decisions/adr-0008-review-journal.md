# ADR 0008: Review journal for statistics, and backup format 2

Status: Accepted. Date: 2026-12-30. Phase 02, step 2.

## Problem

Statistics, a daily goal and streaks need the history of ratings. The SDK stores every rating in its `REVIEW_HISTORY` table but has no method that reads it (`sdk-v0.10.0`; LKP proposal L13). The app may not open the User Database itself (ADR 0003, `tool/check_boundaries.dart` forbids Drift and sqlite3 imports).

## Options

| Option | Verdict |
|---|---|
| Wait for L13 | Blocks Phase 02 statistics for an unknown time |
| Read `user.sqlite` directly | Breaks the SDK boundary and the schema ownership of LKP |
| **App-level append-only journal of the ratings the app makes** | Chosen. Statistics only; the SDK keeps scheduling |

## Decision

1. **`review_journal.jsonl`** in the data directory, one JSON object per rating: the SDK's `reviewHistoryId` (event id), card, saved item, grade, UTC time, the device's UTC offset at that moment, the next due time the SDK computed, and the collection being reviewed. Format version `v: 1` per line.
2. **Written after the SDK stored the rating** (`Reviews.rate`). The id is the SDK's review history id, so a retried append is ignored; reading also drops repeated ids. If the journal cannot be written, the rating stays in the SDK and statistics miss that one event; a warning without user text is logged. The journal never feeds the scheduler, so the two cannot disagree about when a card is due.
3. **Local days** come from the offset stored with each event, so a time zone or daylight saving change never moves a past rating to another day.
4. **Statistics start with the journal.** Ratings made before it existed (no version with the journal was released) are not reconstructed; the screen says when counting started.
5. **Backup format 2**: a header line `QLBACKUP 2`, a JSON line with the parts and their lengths, then the User Database image and the journal. Format 1 (the bare database of 1.0.0) still restores; it leaves the current journal in place, because those ratings were really made. A damaged format 2 file is refused before anything changes; the journal of a good one is written to a staging file and replaces the journal only after the SDK restore succeeded.
6. **Android Auto Backup** includes the journal file next to the User Database.
7. **Daily goal** is a device setting in `settings.json` (default 20 ratings, 1 to 500).

## Consequences

- When LKP L13 lands, the statistics can switch to the SDK's history (which also covers ratings made before the journal) and the journal can stay as a cache or be retired; the event format already carries the SDK id to match them.
- The journal grows by about 250 bytes per rating (20 ratings a day is under 2 MB a year).
