# Project status

The single place that says what exists, with evidence. Updated 2026-12-30 (evening): PRs #19 to #22 merged; main at `df18a90`, CI green including the Windows and Android release builds. Code and test results win over older plan text.

Status words: **Verified** (checked on a real device or by a store, record linked), **Tested** (automated tests pass in CI), **Implemented** (code exists, no automated check yet), **Partial**, **Blocked** (needs an outside action, named), **Not started**.

## 1. Releases

| Item | Status | Evidence |
|---|---|---|
| Windows 1.0.0 (MSIX 1.0.0.0, x64) | Submitted to the Microsoft Store, **in certification** (owner, 2026-12-30). Not published | Package SHA-256 `50E294FF1D2E0A52D43B61D18AFBD7565CEF2EEF45C419519885671C9A919782`, built from `fea8fb0`; [submission guide](distribution/microsoft-store-submission.md) |
| Android 1.0.0 | **Blocked**: Play Console account, upload key, closed test of 12 testers for 14 days | [release checklist](distribution/release-checklist.md) |
| Privacy policy page | Verified: https://dienvu1008.github.io/Quick-Lookup/privacy.html returns 200 (2026-12-30) | Pages run on `b7d10a9` |

## 2. Phase 01: Universal Dictionary

Acceptance criteria from [Phase 01](product/phase-01-universal-dictionary.md):

| ID | Status | Evidence |
|---|---|---|
| A-01 Fresh install, second start ≤ 3 s | Verified on this PC and the Note10+ (cold start 343 to 452 ms). Store install not yet seen | [step 7](verification/phase-01-step-7-hardening.md) |
| A-02 Search golden list | Tested (40/40 on the real packs) | `test/golden/real_packs_test.dart`, needs `QL_REAL_PACK_DIR` |
| A-03 Lookup golden sentences | Tested, 19/20. Sentence 5 waits for LKP L9b | same |
| A-04 Entry view | Tested | `test/features/search_entry_test.dart` |
| A-05 Pronunciation | Tested; verified on the phone | `test/core/pronunciation_test.dart`, [step 2](verification/phase-01-step-2-android.md) |
| A-06 User data survives restart and repair | Tested | `test/core/user_data_test.dart` |
| A-07 Backup restore | Tested; verified on the phone | same, [step 4 notes in the changelog](../CHANGELOG.md) |
| A-08, A-09 Missing or damaged pack | Tested | `test/core/lookup_gateway_test.dart` |
| A-10 Airplane mode | Verified on the phone (owner, 2026-12-26) | [step 7](verification/phase-01-step-7-hardening.md) |
| A-11 Windows hotkey in common apps | Verified | [step 5](verification/phase-01-step-5-windows.md) |
| A-12 8 h resident | Verified: 14 h, 2,639 lookups, 155 to 170 MB private | [step 5](verification/phase-01-step-5-windows.md) |
| A-13 Android share and selection menu | Verified (Chrome, Samsung Notes, Samsung Messages). Chat apps have no share button | [step 6](verification/phase-01-step-6-android.md) |
| A-14 Credits | Tested; verified on screen | `test/features/credits_a11y_test.dart` |
| A-15 Performance and accessibility | Verified on the reference devices; screen readers not tested (owner decision) | [step 7](verification/phase-01-step-7-hardening.md) |
| A-16 Store checklists | Windows done. Android blocked (see section 1) | [release checklist](distribution/release-checklist.md) |

Open Phase 01 items: WACK on the 1.0.0 package (needs administrator rights, owner); artwork terms of the icon (owner); Android release signing and Play listing (blocked on the account); LKP L9b and L11 (sent to the LKP repository by the owner, not merged).

## 3. Phase 02: Vocabulary Intelligence

| Step | Status | Evidence |
|---|---|---|
| 1. Review of saved words (FSRS through the SDK, review screen, due badge, add one or all saved words, keyboard: Space and 1 to 4) | Tested; checked by hand on Windows 2026-12-30 (add, due badge, question, answer, waiting state) | `test/core/reviews_test.dart` (8), `test/features/review_session_test.dart` (9), `test/features/review_test.dart` (3); [ADR 0007](decisions/adr-0007-flashcards-fsrs.md) |
| 1b. Review one collection (custom deck): the collection page starts a review of its words only | Tested | 	est/core/reviews_test.dart (collection case) |
| 2. Review statistics, daily goal, streaks, per-collection progress, from an app review journal; backup format 2 | Tested | 	est/features/review_stats_test.dart (7), 	est/core/review_journal_test.dart (7), 	est/features/stats_test.dart (1); [ADR 0008](decisions/adr-0008-review-journal.md). Counts start with the journal; LKP L13 would add the earlier history |
| 3. Remove a card, end a session, review intensity | Blocked on LKP L14 and L15 | same |
| 4. Word families, collocations, synonyms | Blocked on data: the dataset has no word relations (`wordRelation = 0`, LKP L6) | [roadmap](planning/roadmap.md) |
| 5. Vocabulary export as CSV | Tested | `test/features/vocabulary_csv_test.dart` (6), `test/features/vocabulary_test.dart` (export case) |
| 6. Vocabulary import from CSV | Tested. Rows are matched by `sense_id` only: rows from another dataset are skipped and counted, never guessed. Merges tags and collections, fills empty notes, deletes nothing | `test/core/word_list_import_test.dart` (8) |

## 4. Phases 03 and 04

| Area | Status | Why |
|---|---|---|
| Reading mode, Words tab: distinct words of the passage with translation, context sentence, saved and not-found marks, filter, save one, selected or all into a collection | Tested | 	est/features/reading_vocabulary_test.dart (4), 	est/features/reading_test.dart (Words tab case) |
| Reading mode: paste a text, tap any word or phrase, meaning in its sentence's context; language guessed from the script; offline; the text is not stored | Tested; checked by hand on Windows 2026-12-30 | 	est/features/reading_text_test.dart (10), 	est/features/reading_test.dart (2) |
| OCR on Windows (image file, copied image; Windows.Media.Ocr, offline) into reading mode | Tested; verified on Windows 2026-12-30 with a dev build on a separate data folder (test image recognized exactly) | 	est/core/ocr_test.dart (11), 	est/features/reading_test.dart (3 OCR cases); [ADR 0009](decisions/adr-0009-on-device-ocr.md) |
| OCR on Android | Foundation complete, provider deferred: ML Kit needs the owner's acceptance of Google's terms; Tesseract is the open-source fallback | [ADR 0009](decisions/adr-0009-on-device-ocr.md) |
| Subtitles, transcripts | Not started | |
| AI assistant foundation: task catalog with output schema, timeout, failure reasons, persistent consent, AI-generated label; no provider ships, no control shown | Tested (fake providers through the real SDK: no request before consent or after withdrawal, schema refusal, timeout) | 	est/core/assistant_test.dart (5); [ADR 0012](decisions/adr-0012-assistant-and-speech.md) |
| AI provider (local model or cloud) | Owner decision: cost, privacy, offline | [ADR 0012](decisions/adr-0012-assistant-and-speech.md) |
| Speech recognition, pronunciation assessment | Evaluated, not built: needs the microphone permission (store and policy changes) and, for assessment, a phoneme-scoring provider | [ADR 0012](decisions/adr-0012-assistant-and-speech.md) |
| Language registry: one place for every language fact; one guesser (script, letters, words); fr, ja, ko prepared but not offered | Tested | 	est/core/language_registry_test.dart (7); [ADR 0010](decisions/adr-0010-language-registry.md) with the add-a-language checklist |
| More languages (fr, ja, ko) as dictionary languages | Blocked on data: LKP Dataset_Release and language strategies | [ADR 0010](decisions/adr-0010-language-registry.md) |
| Sync | Prepared: options compared, folder sync recommended, needs LKP L16 (merge); no provider chosen | [ADR 0011](decisions/adr-0011-sync-preparation.md) |
| Browser extension, public API | Not started | |

## 5. Known limitations

- Lookup of an inflected phrasal verb ("looked up") finds "look", not "look up" (LKP L9b).
- Vietnamese packs store combining words as `inflection` forms; the SDK ignores them for Vietnamese (LKP L11).
- On Windows the SDK's SQLite work runs on the window thread; keyboard input can wait 50 to 400 ms after a lookup (risk R-29, LKP L12).
- Review: no statistics, streaks or per-user scheduling settings yet (LKP L13 to L15).

## 6. Android verification

| Check | Status |
|---|---|
| Release build of the AAB on CI (`main`, run after #21) | Passed |
| Unit and widget tests (shared Dart code, 198) | Passed on CI and locally |
| Physical device (review, reading mode, Words tab, statistics, Auto Backup of the journal) | **Blocked**: the phone is unavailable |
| Emulator | **Blocked**: the AVD `Medium_Phone_API_37.0` has no downloaded system image, and the PC has no hypervisor driver (`emulator -accel-check`); installing either needs administrator rights |

## 7. Decisions and actions needed from the owner

| Item | Blocks | What is needed |
|---|---|---|
| Microsoft Store certification result | Windows 1.0.0 publication | Watch Partner Center; send the report if it fails |
| WACK run as administrator | Evidence for the Store package | Run `appcert.exe` on the installed test-signed 1.0.0 package |
| Play Console account, upload key, 12 testers for 14 days | Android 1.0.0 | Account and identity are the owner's; the key must stay outside the repository |
| Phone or emulator for Android checks | Section 6 | Phone with wireless debugging, or an x86_64 system image plus the hypervisor driver |
| LKP L9b, L11 (prompt given), L13 to L16 | Phrasal verbs, Vietnamese forms, full review history, card removal, FSRS settings, sync merge | Work in the LKP repository, then a new SDK tag |
| AI provider (local model or cloud) | Assistant features | ADR 0012 options; a consent screen and policy update come with it |
| Microphone for speech | Speech recognition, practice | Accept the permission and store declaration change (ADR 0012) |
| Android OCR engine | OCR on Android | Accept Google ML Kit terms, or choose Tesseract (ADR 0009) |
| Datasets with word relations; fr, ja, ko | Word families, new languages | New LKP Dataset_Releases (ADR 0010 checklist) |
| Sync | Cross-device data | Approve folder sync (ADR 0011) and LKP L16 |

## 8. Next task

1. Release 1.1.0 for Windows from `main` (review, statistics, reading mode with Words tab and OCR): version bump, `make_msix.ps1`, test-signed install on the other PC, then a Store update submission after 1.0.0 is published.
2. When LKP tags a new SDK: upgrade PR with the integration suite as gate (L9b, L11, L13).
3. Phase 02 relationships as soon as a dataset has word relations: entry sections behind a capability check.