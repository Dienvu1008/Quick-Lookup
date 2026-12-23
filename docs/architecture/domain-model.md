# Domain model

Quick Lookup does not define a dictionary data model. It uses the SDK's types, which `lexicon_sdk` re-exports from `lexicon_core`.
This document lists what the application uses, and the small application-owned types that sit around them.
Authoritative definitions: LKP `docs/domain-model.md` and `docs/database-schema.md` (read them for field-level detail; they are not copied here to avoid drift).

## 1. SDK types used (not owned by Quick Lookup)

| Type | Meaning | Where used |
|---|---|---|
| `LanguageCode` | BCP 47 tag (`en`, `vi`, `de`, `zh`) | Everywhere |
| `Lexeme` | A headword in one language (lemma, part of speech) | Entry header |
| `WordSense` | One meaning of a lexeme, with a definition | Entry body, save target |
| `LexemeForm` | Inflected form, Traditional spelling, pinyin | Entry "forms" section |
| `Pronunciation` | IPA and regional variant | Entry header |
| `Translation`, `TranslationEntry` | Direct or indirect translation to a target language; indirect entries name the pivot sense | Entry "translations" |
| `ExampleSentence` | Tatoeba sentence with translations | Entry examples, tap-to-lookup |
| `AudioClip` | MP3 bytes, region, license, credit | Pronunciation button |
| `Illustration` | Image bytes, media type, credit | Entry header |
| `WordRelation` | Synonym, antonym, etc. (no data in 2026.12.18) | Phase 02 |
| `SearchResult` | Headword, gloss, language, match kind | Search list |
| `Token`, `LookupContext`, `LookupResult`, `LookupCandidate`, `LookupMatchKind` | Result of tokenizing text and looking up one token | Popup, tap-to-lookup |
| `SavedVocabularyItem`, `Collection`, `LookupHistoryEntry`, `HistoryLookupContext` | User data in the User Database | Vocabulary, history |
| `PackInfo`, `PackTier`, `CatalogEntry`, `BundledPackIssue` | Installed pack facts and problems | Dataset manager |
| `DataSource`, `RecordAttribution` | Provenance and licenses | Credits, entry source link |
| `StableId` | Stable identifier that survives dataset releases | Persisted references |

## 2. Application-owned types

| Type | Purpose | Persistence |
|---|---|---|
| `AppSettings` | Display languages (ordered, default `[vi, en]`), default source language, history on/off, theme, text scale, popup options, hotkey binding, middle-click option | JSON file in the app support directory |
| `LookupRequest` | Text, source language (or auto), optional sentence context, origin (`hotkey`, `clipboard`, `share`, `processText`, `deepLink`, `search`) | In memory only |
| `Outcome<T>` | UI-level result: `data`, `empty`, `unavailable(reason)`, `packProblem(packs, cause)`, `failed(message, retry)` | In memory |
| `LanguageInstallState` | Per language: not installed, downloading, preparing, ready, damaged | Derived from SDK `packs` and `packProblems` and the Android PAD status |
| `DatasetCompatibility` | Table of supported dataset release ranges per app version | A text file in the repository |
| `PopupState` | Compact or expanded, pinned, last position and size per monitor | `AppSettings` |

## 3. Data ownership and separation

```text
Knowledge Database (packs, read-only, shipped)      User Database (read-write, user's device)
 ├─ lexemes, senses, forms, translations,            ├─ saved items (stable ids + snapshots)
 │  examples, pronunciations, audio, media           ├─ collections, tags, notes
 └─ pack_info, pack_source                           ├─ lookup history
                                                     ├─ flashcard and review state (Phase 02)
          never written by Quick Lookup              └─ user dictionary entries (ids start with "u-")
```

- Saved items reference dataset records by `StableId`. After a dataset release change, items whose records disappear become **orphaned with their snapshot**; the UI shows them with a note and still allows opening the snapshot.
- Quick Lookup writes user data only through `sdk.learning` and `sdk.userDictionary`.
- Settings are not in the User Database (they are device-specific and must not enter backups unintentionally).

## 4. Identifiers and synchronization

User-data identifiers come from the SDK (`StableId`). For future synchronization, these are the stable keys; see [synchronization strategy](synchronization-strategy.md).

## 5. Open modelling questions

- Whether `sdk.userDictionary` ("Added by you") is exposed in Phase 01. Default: not exposed; revisit after the closed test.
- Whether history should store sentence context. The SDK stores it in `HistoryLookupContext`; the privacy default for Quick Lookup is to **store the token and sentence only when history is on**, and to document it in the privacy policy.
