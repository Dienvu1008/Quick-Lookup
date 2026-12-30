# Changelog

All notable changes to this project are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/). The project uses
[Semantic Versioning](https://semver.org) once an application release exists.

## [Unreleased]

### Changed
- Language facts (voice locales, English pivot rule, asset packs, warm-up words, translation target) come from one language registry, and lookup and reading mode share one language guesser; French, Japanese and Korean are registered but not offered until a dataset has them (ADR 0010).
- Fixes from the review of PR #19: exported CSV values that start like a formula get a leading apostrophe (CSV injection), removed again on import; a quote inside an unquoted CSV field is text and an unclosed quote is refused instead of swallowing rows; import reads semicolon and tab separated files and UTF-16, counts partial write failures, and stops before writing when collections cannot be read; the review keys keep working after a mouse click; a failed rating can be retried; the offer to add all words appears only while no card exists; the due badge refreshes after a restore or an import; the reading screen keeps its tap recognizers per sentence and locks the language while preparing; the reading intro says that an opened word is kept in history with its sentence.
- `lexicon_sdk` `sdk-v0.10.0`: search finds base forms itself (the app's tokenizer workaround is removed) and tap-to-lookup of "looked" offers "look". A headword spelled exactly as typed ranks first ("house" before "House").

### Added
- Assistant foundation (no provider, nothing visible): tasks with an output schema, timeout, persistent consent for cloud providers (`consent.json`), answers typed as AI-generated (ADR 0012).
- Phase 03 step 2: text from images on Windows. Reading mode takes the text of an image file or a copied picture with the built-in Windows OCR (on the device, offline), in the OCR language that matches the chosen reading language; the text is joined into paragraphs and shown with the image for checking before reading. Images are never saved. Android has no OCR yet (ADR 0009).
- Development builds accept `--dart-define=QL_DATA_DIR=<folder>` so manual checks use a separate data folder.
- Phase 02 step 2: review statistics. Today's ratings against a daily goal (default 20, changeable), current and longest streak, total, days the goal was reached, share of Again, the last 30 days as bars, and per collection words, cards, due cards and ratings in 7 days. They come from an app-level review journal (one line per rating, keyed by the SDK's review history id, local day from the stored UTC offset); scheduling stays in the SDK. Backups are now format 2 (User Database plus journal); format 1 backups still restore. ADR 0008.
- Reading mode: a Words tab lists the distinct words of the passage (repeats counted once), looks each up in its sentence, shows the Vietnamese translation and definition, marks words already saved and words not in the dictionary, filters them, and saves one, several or all unsaved words, optionally into an existing or new collection.
- Phase 03 step 1: reading mode. Paste or type a text, then tap any word or phrase to see its meaning in the context of its sentence. The language is guessed from the text and can be changed; nothing is stored except the lookup history entry of an opened word. Each candidate shows its Vietnamese translation above the definition.
- A CSV word list imports back (matched by sense id; tags and collections merged, empty notes filled, nothing deleted; rows that match no installed meaning are counted, not guessed).
- Review: Space shows the answer, 1 to 4 rate it. A collection can be reviewed on its own from its page.
- Saved words export as a CSV file (headword, definition, language, tags, note, collections, saved date, sense id; UTF-8 with a byte order mark) from the Saved words menu.
- Phase 02 step 1: review of saved words. A saved word can join the review deck; the review screen shows the due cards (question, answer, Again, Hard, Good, Easy) with the SDK's FSRS scheduler; the home screen shows how many cards are due. Cards are in the User Database, so backup and restore include them. ADR 0007.
- Windows release candidate 1.0.0 (`pubspec.yaml` 1.0.0+1): MSIX 1.0.0.0 with the MSVC runtime DLLs inside the package, and a Microsoft Store submission guide (`docs/distribution/microsoft-store-submission.md`).
- Phase 01 step 8 (part 1): app icon on Android and Windows, MSIX packaging with start at sign-in, store listing and privacy policy drafts.
- Phase 01 step 7: Credits and licenses screen (sources from the SDK, CC BY-SA 4.0 statement, license texts); accessibility fixes (labels, 48 dp tap targets) checked by guideline tests; Vietnamese strings reviewed.
- Phase 01 step 6 (Android): "Quick Lookup" in other apps' selection menu and share sheet, `quicklookup://lookup` links and a Quick Settings tile for the clipboard; the entry opens in the running app and Back returns to the app the text came from.
- Phase 01 step 5 (Windows): hotkey lookup of the selected text in any app (UI Automation first, then a simulated copy that restores the clipboard), compact popup at the cursor, tray icon and menu, Settings for the hotkey and the capture method, keep running in the tray, start at sign-in, single instance.
- Phase 01 step 4: saved words with notes, tags and collections; lookup history with an off switch; backup export and restore; Android Auto Backup of the User Database only.
- Phase 01 step 3: search with language scope and suggestions, entry view (translations with indirect ones labelled, senses, examples, forms, IPA, pronunciation, pictures, source), tap-to-lookup in example sentences, a status screen, and golden tests against the real packs. The temporary pronunciation check is replaced by the entry's pronounce button.
- Phase 01 step 2b: dataset delivery on Android (Play Asset Delivery asset packs, a linked pack directory, automatic request of fast-follow packs, a language manager with English installed alongside German and Chinese, Repair for damaged packs); verified on a phone in local-testing mode.
- Phase 01 step 2a: pronunciation (recordings of audio packs first, then the device voice; a missing voice is reported), local diagnostic log without user text, and a temporary pronunciation check on the status screen.
- Phase 01 step 1: Flutter application `com.dienvu1008.quicklookup` (Android, Windows) with Riverpod, English and Vietnamese UI strings, an SDK gateway that opens the bundled packs and reports pack problems, and a status screen.
- `tool/check_boundaries.dart`: fails on imports of LKP internal packages, Drift or sqlite3, and on SDK imports outside `lib/core/`.
- CI for the application: static checks, tests on real sample packs, Android debug compile on native changes, release builds on `main`.
- Apache-2.0 `LICENSE` and `NOTICE`; `docs/compatibility.md`.
- Spikes S1, S3, S5, S6 and S7 with results in `docs/spikes/`.
- Phase 00 documentation set: product, architecture, planning, engineering, distribution and decision records.
- `experiments/sdk-consumer-probe`: external Flutter consumer of `lexicon_sdk` through a git dependency on `sdk-v0.9.0`.
- CI foundation: documentation link check, SDK probe analysis, SDK tag pin check, single `gate` job.
- Dependabot configuration for GitHub Actions and pub; issue and pull request templates.
