# Product requirements (PRD)

Status: Draft for owner approval. Applies to Phase 01 unless a row says otherwise.
Priorities: **P0** blocks the store release, **P1** planned for the release but may slip one point release, **P2** later phase.
Every P0 requirement has acceptance criteria in [Phase 01](phase-01-universal-dictionary.md) and tests in the [testing strategy](../engineering/testing-strategy.md).

## 1. Personas and use cases

These are working hypotheses to validate with the closed test, not research findings.

| Persona | Situation | Key need | Use cases |
|---|---|---|---|
| **Reader-learner** (Vietnamese speaker reading English, German or Chinese documents) | PDF, web article or e-book on Windows | Look up a word without leaving the document, see the meaning in Vietnamese and English | UC-1, UC-2, UC-5 |
| **Mobile reader** | Chat, social, browser or reader app on Android | Look up selected text from any app | UC-3, UC-4 |
| **Professional** (developer or office worker reading foreign-language documents) | IDE, Office, email | Quick meaning of a term or phrasal verb | UC-1, UC-2 |
| **Vocabulary builder** | Any | Keep words found in the wild and revisit them | UC-5, UC-6 |
| **Offline traveler or student** | No or poor network | Everything works offline | all |

| ID | Use case | Flow |
|---|---|---|
| UC-1 | Windows hotkey lookup | Select text in any app, press the hotkey, a compact popup shows the entry, press Esc to dismiss, focus returns to the original app |
| UC-2 | Windows clipboard lookup | Copy text, press the hotkey, the popup shows the entry for the clipboard text |
| UC-3 | Android share to lookup | Select text, choose Share or "Quick Lookup" in the selection menu, see the entry |
| UC-4 | Android quick search | Open the app (or Quick Settings tile), type, see suggestions then an entry |
| UC-5 | Save a word | From an entry, save a sense, optionally add to a collection, add a note or tag |
| UC-6 | Revisit | Browse saved words and history, reopen an entry |
| UC-7 | Understand an expression in context | Tap words inside an example sentence or pasted text and see their entries, with multiword units kept together |
| UC-8 | Recover from a damaged or missing language pack | App explains which language is affected, other languages keep working, offers repair or reinstall |
| UC-9 | Back up and restore | Export vocabulary and history to a file, restore on another device |

## 2. Functional requirements

| ID | Requirement | Priority | Source of capability |
|---|---|---|---|
| F-01 | Search a word or phrase in a chosen source language with autocomplete, in en, vi, de, zh | P0 | `sdk.search`, `sdk.autocomplete` |
| F-02 | Optional unscoped search across installed languages (debounced, labeled) | P1 | `sdk.search` without source language |
| F-03 | Entry view: headword, part of speech, senses, translations in the user's display languages (default vi, en), examples with translations, forms, IPA | P0 | `sdk.knowledge.*`, `getTranslationsByLanguage` |
| F-04 | Show indirect translations as such (labelled, with the pivot sense) | P0 | `TranslationEntry.isIndirect` |
| F-05 | Tokenized text with tap-to-lookup, multiword tokens kept together | P0 | `sdk.tokenize`, `sdk.lookupToken` |
| F-06 | Lookup from selected text with sentence context, candidates ranked, no claim of automatic sense choice | P0 | `lookupToken`, `LookupResult.candidates` |
| F-07 | German separable verb and compound-part results, Chinese character parts, labeled by `LookupMatchKind` | P0 | `LookupMatchKind` |
| F-08 | Pronunciation: play a recording when the audio pack has one, else the device voice | P0 | `knowledge.getAudioClips`, `withAudioPlayer`, `speak` |
| F-09 | Show illustrations when a media pack has one (emoji SVG) | P1 | `knowledge.getIllustrations` |
| F-10 | Save a sense, collections, tags, notes, remove | P0 | `sdk.learning` |
| F-11 | Lookup history with clear, delete one, and an off switch | P0 | `recordLookup`, `setLookupHistoryEnabled` |
| F-12 | Backup to file and restore | P0 | `exportBackup`, `restoreBackup` |
| F-13 | Credits and Licenses screen from SDK data, with license texts and CC BY-SA statement | P0 | `dataSources`, `requiredLicenseTexts` |
| F-14 | Settings: display languages, default source language, history, theme, text size, popup behavior, hotkey | P0 | app |
| F-15 | Dataset manager: first-run preparation with progress, pack status, damaged or missing pack explanation, repair | P0 | `openBundledPacks`, `packProblems`, `PackManager` |
| F-16 | Android language manager: install and remove on-demand language packs | P0 | Play Asset Delivery |
| F-17 | Windows: global hotkey lookup popup, tray resident, always-on-top, positioned at cursor, Esc to hide | P0 | native |
| F-18 | Windows: clipboard lookup | P0 | native |
| F-19 | Windows: middle-click (with required modifier) lookup, off by default | P1, spike-gated | native hook |
| F-20 | Android: share target and text-selection menu entry | P0 | intents |
| F-21 | Android: deep links `quicklookup://lookup?...` | P1 | intents |
| F-22 | Android: Quick Settings tile | P1 | `TileService` |
| F-23 | Onboarding: choose display languages and (Android) languages to install | P0 | app |
| F-24 | Flashcards, FSRS review, smart groups | P2 (Phase 02) | `learning_engine` exists, UI deferred |
| F-25 | Synonyms, antonyms, word families, collocations | P2: no data in 2026.12.18 | needs LKP dataset task |
| F-26 | OCR, subtitles, AI explanations, pronunciation assessment, speaking practice | P2 (Phase 03) | interfaces only |

## 3. Non-functional requirements

| ID | Requirement | Target |
|---|---|---|
| N-01 | Offline: all P0 features except store updates and dataset download work with no network | 100 % of P0 UC tests pass in airplane mode |
| N-02 | Latency and memory | [Performance requirements](../engineering/performance-requirements.md) |
| N-03 | Privacy: no account, no analytics SDK, no network calls in Phase 01 except store-managed delivery | Verified by a network-traffic test |
| N-04 | Permissions minimal: Android `INTERNET` not requested in Phase 01 (spike S3: Play Asset Delivery does not add it); other permissions added by libraries are reviewed in the manifest audit; no overlay, accessibility, storage-wide or clipboard-background permission | Manifest audit in CI |
| N-05 | Data integrity: user database survives app update, crash and pack repair; migrations are all-or-nothing (SDK tests) | Update test from previous build |
| N-06 | Accessibility: screen reader labels, text scaling to 200 %, contrast, keyboard operation on Windows | Manual checklist plus automated semantics tests |
| N-07 | Localization: UI in English and Vietnamese at launch; strings externalized | ARB files, no hard-coded strings |
| N-08 | Resilience: no unhandled exception reaches the user as a blank screen; SDK `Result` errors map to explained states | Error-state widget tests |
| N-09 | Attribution: every shown definition can display its source | Entry view test |

## 4. Out of scope for Phase 01

Browser extensions, cloud sync, accounts, AI, ASR, pronunciation assessment, OCR, subtitles, overlay bubbles on Android, relations (no data),
iOS and macOS, Linux.
