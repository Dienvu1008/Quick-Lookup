# ADR 0010: Language registry and the path to new languages

Status: Accepted. Date: 2026-12-30. Phase 04, step 1.

## Problem

Language facts were spread over the app: the device-voice locales, the rule that German and Chinese need English, the four Android asset packs, the warm-up words, two separate language guessers (lookup and reading mode) and the Vietnamese translation target written as `'vi'` in five places. Adding French, Japanese or Korean would mean finding all of them.

## Decision

1. **`lib/core/languages/language_registry.dart`** holds one `LanguageInfo` per language: tag, script, voice locale, whether translations go through English, warm-up word, marking letters and common words, and `inDataset`. `Languages.translationTarget` (`vi`) and `Languages.pivot` (`en`) replace the literals.
2. **One guesser**, `Languages.guess`, by script (Hangul, kana, Han), then language-specific letters and common words. Vietnamese is recognized only by letters French and German do not use, so French accents never read as Vietnamese. A guess that is not installed falls back to English, then to the first candidate.
3. **French, Japanese and Korean are registered with `inDataset: false`**: detection, voice locale and UI names exist, but they are not dictionary languages. The app offers a language only when its packs are installed (`catalog.json`, `installedLanguages`), never because it is in this list. Real support needs an LKP Dataset_Release with packs and a language strategy (tokenizer, forms) in LKP.
4. Android asset packs and `dictionaryLanguages` are derived from the registry's dataset languages.

## Adding a language (checklist)

| Step | Where | Check |
|---|---|---|
| 1. Source data with license and provenance (Wiktionary edition via Kaikki, other sources) | LKP | License compatible with CC BY-SA 4.0 distribution; listed in `LICENSE-DATA.txt` and `pack_source` |
| 2. Language strategy: tokenizer (word segmentation for ja and zh-like scripts, Hangul syllables for ko), lemma forms | LKP `lexicon_interactive_text` | Golden sentences per language |
| 3. Dataset_Release and packs (`<lang>-core`, `-ext`, `-audio`, `-media`) with `catalog.json` and SHA-256 | LKP release | `dataset check`; sizes under the Play asset-pack limit (1.5 GB) |
| 4. Registry entry: set `inDataset: true` | This repository | `test/core/language_registry_test.dart` |
| 5. UI strings: `languageName` in every ARB | `lib/l10n` | `flutter gen-l10n` |
| 6. Android asset packs `lang_<tag>`, `audio_<tag>` (fast-follow or on-demand) | `android/` | Build of the AAB; device install of the pack |
| 7. Golden search and lookup lists for the language | `test/golden` | A-02 and A-03 style lists pass on the real packs |
| 8. Store listings and Credits | `docs/distribution` | Credits list the new sources (A-14) |

Synthetic fixtures (`SampleBundle`) test the app side of steps 4 to 7; they are never presented as dictionary data.

## Consequences

- The UI already names French, Japanese and Korean; nothing else changes until a dataset exists.
- The reading-mode and lookup guessers can no longer disagree.
