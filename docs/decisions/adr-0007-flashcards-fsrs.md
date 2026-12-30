# ADR 0007: Flashcards and review with the SDK's FSRS scheduler

Status: Accepted. Date: 2026-12-30. Phase 02, step 1.

## Problem

Phase 02 turns saved words into a review routine. The SDK (`sdk-v0.10.0`) already has flashcards, review history and two schedulers: SM-2 (default) and FSRS-6. The roadmap says the app writes no scheduling code.

## Decision

1. **The app calls the SDK; it schedules nothing.** `lib/core/sdk/reviews.dart` wraps `sdk.learning` (`enableFlashcard`, `getDueFlashcards`, `submitReview`) and returns app views. Feature code never sees SDK types (ADR 0003).
2. **FSRS from the first card.** The gateway builds the SDK with `withSrsAlgorithm(SrsAlgorithmChoice.fsrs)`. A card keeps the algorithm it was created with, so no card exists yet that would need a conversion (`rescheduleFromHistory` stays unused). A test fails if the default silently returns to SM-2 (a new card rated Good must come back within an hour, SM-2 would say one day).
3. **Four ratings, FSRS names.** Again, Hard, Good, Easy (`ReviewGrade`), mapped to the SDK's `ReviewRating` through `reviewRatingOf`.
4. **The session logic lives in a plain controller** (`features/review/review_session.dart`): it takes the due cards, asks for a rating, and keeps a card in the session while its new due time is within 30 minutes (FSRS learning steps of 1 and 10 minutes). It holds no scheduling rule, takes the clock as a parameter, and is tested without widgets.
5. **A card is created by the user**, from a saved word ("Add to review") or for all saved words at once. Saving a word does not create a card, so lookup stays free of side effects.
6. **No daily new-card limit yet.** Cards exist only when the user adds them. A session shows at most 50 due cards; the rest stay due.

## Consequences

- Reviews are stored in the SDK's User Database, so they are part of the existing backup, Auto Backup and restore. A test covers a backup round trip.
- Removing a saved word removes its card (SDK behavior, covered by a test).
- No review session is stored: the SDK has no way to end one (`ReviewSessionState.ended` is never written), so the app does not call `startReviewSession`.

## Limits that need LKP changes (proposals L13 to L15, see [SDK integration](../architecture/sdk-integration.md))

- No read access to review history, so no persistent statistics, retention curve or streak.
- No way to remove a card without removing the saved word.
- No per-user FSRS parameters (desired retention is fixed at the SDK default 0.9).

These are proposals. Nothing in LKP is changed by this ADR.
