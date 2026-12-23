# Product vision

**Quick Lookup: Universal Language Companion. Understand. Remember. Communicate.**

## Positioning

People meet unfamiliar words everywhere: a PDF, a browser tab, a chat, a code comment, a subtitle. Today they
switch to another app or website, type the word, read an ad-heavy page, and lose their place.

Quick Lookup answers in place, offline, without an account, and keeps what the user looked up so it can turn into
knowledge. It does this on top of a structured multilingual lexical platform (LKP) rather than scraping web pages
or calling an AI service for every word.

| Pillar | Meaning in the product | Phase |
|---|---|---|
| Understand | Instant, correct lookup of words and expressions in context, from anywhere on the device | 01 |
| Remember | Saved words, collections, history now; spaced review and smart groups later | 01 basic, 02 full |
| Communicate | Pronunciation, phrasebook, speaking practice, grammar help | 01 playback, 03 practice |

## Principles

1. **Instant.** Lookup feels immediate. Targets are in [performance requirements](../engineering/performance-requirements.md).
2. **Authoritative.** Dictionary content comes from the dataset with visible sources. AI never replaces it and is optional, labeled and consent-gated.
3. **Offline and private by default.** Core lookup, vocabulary and history work with no network and no account. Nothing leaves the device unless the user turns on a feature that says so.
4. **Reachable from other apps.** The product's distinct value is the system-wide entry point, not the in-app search box.
5. **Honest coverage.** The app shows what the installed data supports. It does not promise language pairs, relations or senses that the packs lack.
6. **Ship, then learn.** The first store release contains Phase 01 only. Later phases follow real usage, not a fixed feature list.

## Differentiators and their evidence

| Claim | Evidence in the current LKP |
|---|---|
| Works fully offline with large coverage | 16 packs, 2.94 GB; core+ext cover about 98,924 + 33,404 en lexemes, 85,478 + 23,412 de, 34,305 + 24,768 vi, 82,846 + 21,449 zh |
| Phrases and multiword expressions | The tokenizer returns `give up`, `last year`, `out of` as single tokens in probe runs |
| German separable verbs and compounds | Probe: `Ich rufe dich an` returns `anrufen` first; compound parts supported |
| Chinese segmentation, Traditional and Simplified | Probe: segmentation of `我今天去学校学习汉语。`; search matches Traditional spellings |
| Recorded pronunciation | Audio packs (en 26,289 lexemes with audio, de, vi, zh); TTS fallback |
| Clear data provenance | `dataSources()` returned 36 sources with licenses |

## Not goals

- Replacing a full language-learning course.
- A cloud dictionary service, ads, or an account system in Phase 01.
- Covering languages beyond en, vi, de, zh before the first release.
- Browser extensions, OCR, subtitles and conversational AI before the first release.
