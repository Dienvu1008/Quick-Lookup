import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/licenses.dart';

import '../languages/language_registry.dart';
import '../storage/review_journal.dart';
import 'assistant.dart';
import 'outcome.dart';
import 'reviews.dart';
import 'user_data.dart';
import 'views.dart';

/// What the app knows about the opened dictionary.
final class DictionaryStatus {
  DictionaryStatus({
    required this.packs,
    required this.problems,
    required this.languages,
    required this.openMilliseconds,
  });

  final List<PackInfo> packs;
  final List<BundledPackProblem> problems;
  final List<String> languages;
  final int openMilliseconds;
}

/// Where a pronunciation came from.
enum PronunciationSource { recording, deviceVoice, other }

/// Optional speech parts wired into the SDK when the gateway opens.
final class SpeechSetup {
  const SpeechSetup({required this.voice, this.playClip});

  /// The device voice (TTS fallback).
  final NativeOsTtsProvider voice;

  /// Plays audio-pack recordings; without it only the device voice is used.
  final Future<void> Function(AudioClip clip)? playClip;
}

/// The only owner of the [LexiconSdk] instance (ADR 0003). Features talk to
/// services built on this class, never to the SDK directly.
final class LookupGateway {
  LookupGateway._(this._sdk, this.status, this._logger, this.journal);

  final LexiconSdk _sdk;
  final DictionaryStatus status;
  final LkpLogger _logger;

  /// The app's own record of ratings, for statistics (ADR 0008).
  final ReviewJournal journal;

  /// Saved words, collections, history and backup.
  late final UserData userData = UserData(_sdk, _logger, journal: journal);

  /// Flashcards and reviews of the saved words (FSRS, ADR 0007).
  late final Reviews reviews = Reviews(_sdk, userData, _logger, journal);

  /// The optional AI assistant; unavailable unless a provider was given to
  /// [open] (none ships, ADR 0012).
  late final Assistant assistant = Assistant(_sdk, _logger);

  /// Opens the packs shipped in [packDirectory] (with their `catalog.json`)
  /// read-only and in place. [dataDirectory] must be writable; it holds the
  /// User Database and the verification state.
  static Future<Outcome<LookupGateway>> open({
    required Directory packDirectory,
    required Directory dataDirectory,
    required String appVersion,
    SpeechSetup? speech,
    LkpLogger logger = const NoopLogger(),
    AiProviderAdapter? aiProvider,
  }) async {
    if (!File(
      '${packDirectory.path}${Platform.pathSeparator}catalog.json',
    ).existsSync()) {
      logger.log(LogEvent(LogLevel.warning, 'dictionary_no_catalog'));
      return const Unavailable('no-catalog');
    }
    if (!dataDirectory.existsSync()) {
      dataDirectory.createSync(recursive: true);
    }
    // FSRS from the first card: the SDK default is SM-2, and cards keep the
    // algorithm they were created with (ADR 0007).
    final builder = LexiconSdkBuilder()
      ..withLogger(logger)
      ..withSrsAlgorithm(SrsAlgorithmChoice.fsrs)
      // Consent decisions persist, so a cloud provider can never send text
      // before the user agreed (ADR 0012).
      ..withConsentStore(
        FileConsentStore(
          File(
            '${dataDirectory.path}${Platform.pathSeparator}${FileConsentStore.fileName}',
          ),
        ),
      );
    if (aiProvider != null) builder.withAiProvider(aiProvider);
    if (speech != null) {
      builder.withTtsProviders(native: speech.voice);
      if (speech.playClip != null) builder.withAudioPlayer(speech.playClip!);
    }
    final sep = Platform.pathSeparator;
    final watch = Stopwatch()..start();
    final opened = await builder.openBundledPacks(
      directory: packDirectory,
      appVersion: appVersion,
      verificationState: File('${dataDirectory.path}${sep}pack_check.json'),
      userDatabase: File('${dataDirectory.path}${sep}user.sqlite'),
    );
    switch (opened) {
      case Success(:final value):
        final status = DictionaryStatus(
          packs: value.packs,
          problems: value.packProblems,
          languages: [for (final l in value.installedLanguages) l.tag]..sort(),
          openMilliseconds: watch.elapsedMilliseconds,
        );
        logger.log(
          LogEvent(
            LogLevel.info,
            'dictionary_opened',
            context: {
              'ms': status.openMilliseconds,
              'packs': status.packs.length,
              'problems': status.problems.length,
            },
          ),
        );
        if (value.packs.isEmpty) {
          await value.close();
          return const Unavailable('no-usable-pack');
        }
        final journal = ReviewJournal(
          File('${dataDirectory.path}$sep${ReviewJournal.fileName}'),
        );
        return Ready(LookupGateway._(value, status, logger, journal));
      case Failure(:final error):
        logger.log(LogEvent.fromError(error));
        return Failed(error.message);
    }
  }

  /// Says [text] in [languageTag]: the word's recording when an audio pack
  /// has one, else the device voice. A missing voice is `Unavailable`.
  Future<Outcome<PronunciationSource>> pronounce(
    String text,
    String languageTag,
  ) async {
    final lang = LanguageCode.parse(languageTag);
    if (lang case Failure()) return const Unavailable('bad-language');
    final r = await _sdk.speak(text, lang.valueOrNull!);
    switch (r) {
      case Success(:final value):
        return Ready(switch (value.source) {
          TtsSource.localAsset => PronunciationSource.recording,
          TtsSource.nativeOs => PronunciationSource.deviceVoice,
          TtsSource.optionalProvider => PronunciationSource.other,
        });
      case Failure(:final error):
        _logger.log(LogEvent.fromError(error, level: LogLevel.warning));
        return switch (error) {
          // The chain reports "no voice installed" as NotFoundError and a
          // failing provider as ProviderUnavailableError.
          ProviderUnavailableError() ||
          NotFoundError() => const Unavailable('no-voice'),
          CapabilityUnavailableError() => const Unavailable('no-speech'),
          _ => Failed(error.message),
        };
    }
  }

  // --- Search ---------------------------------------------------------------

  /// Searches [query] in [sourceLanguage], or in every installed language
  /// when null. One hit per headword and language, in the SDK's ranking
  /// order, with a headword spelled exactly as typed first. When there is
  /// none, base forms come first (`children` -> `child`, `Kinder` -> `Kind`).
  Future<Outcome<List<SearchHit>>> search(
    String query, {
    String? sourceLanguage,
    int limit = 20,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return const Ready([]);
    final lang = _language(sourceLanguage);
    if (sourceLanguage != null && lang == null) {
      return const Unavailable('bad-language');
    }
    final watch = Stopwatch()..start();
    final r = await _sdk.search(q, sourceLanguage: lang, limit: limit * 3);
    switch (r) {
      case Success(:final value):
        final byKey = <String, SearchHit>{};
        for (final h in value) {
          final key = '${h.languageCode.tag}|${h.headword}';
          byKey.putIfAbsent(
            key,
            () => SearchHit(
              lexemeId: h.lexemeId.value,
              headword: h.headword,
              gloss: h.gloss,
              language: h.languageCode.tag,
              matchKind: h.matchKind.name,
              matchedField: h.matchedField.name,
            ),
          );
        }
        var hits = byKey.values.toList();
        // The SDK ranks exact headwords ignoring case, then base forms
        // (MatchedField.form, since 0.10.0). A headword spelled exactly as
        // typed comes first ("house" before "House"); with none, base
        // forms do ("children": child before the name "Children").
        final exactCase = [
          for (final h in hits)
            if (h.headword == q) h,
        ];
        final forms = exactCase.isEmpty
            ? [
                for (final h in hits)
                  if (h.matchedField == 'form') h,
              ]
            : const <SearchHit>[];
        hits = [
          ...exactCase,
          ...forms,
          for (final h in hits)
            if (!exactCase.contains(h) && !forms.contains(h)) h,
        ];
        if (hits.length > limit) hits = hits.sublist(0, limit);
        _logger.log(
          LogEvent(
            LogLevel.debug,
            'search',
            context: {
              'ms': watch.elapsedMilliseconds,
              'hits': hits.length,
              'scoped': lang != null,
            },
          ),
        );
        return Ready(hits);
      case Failure(:final error):
        _logger.log(LogEvent.fromError(error, level: LogLevel.warning));
        return Failed(error.message);
    }
  }

  /// Every lexeme spelled [headword] in [languageTag] (noun, verb, name...),
  /// main entries first: most senses first, proper names last.
  Future<Outcome<HeadwordView>> headword(
    String headword,
    String languageTag, {
    List<String> displayLanguages = const [
      Languages.translationTarget,
      Languages.pivot,
    ],
    bool withDetail = true,
  }) async {
    final lang = _language(languageTag);
    if (lang == null) return const Unavailable('bad-language');
    final lexemes =
        (await _sdk.knowledge.findLexemesByLemma(
          headword,
          languageCode: lang,
        )).valueOrNull ??
        const <Lexeme>[];
    if (lexemes.isEmpty) return const Unavailable('not-found');
    // Order by a cheap sense count, then build each entry once: full detail
    // for the main entry, definitions for the others. Building entries twice
    // took 0.7 to 2.3 s for "house" and "bank" (2026-12-24).
    bool isName(Lexeme l) =>
        l.partOfSpeech == 'name' || l.partOfSpeech == 'proper noun';
    final counts = <String, int>{
      for (final l in lexemes)
        l.id.value:
            ((await _sdk.knowledge.getSenses(l.id)).valueOrNull ?? const [])
                .length,
    };
    final ordered = [...lexemes]
      ..sort((a, b) {
        if (isName(a) != isName(b)) return isName(a) ? 1 : -1;
        return counts[b.id.value]!.compareTo(counts[a.id.value]!);
      });
    final entries = <EntryView>[];
    for (var i = 0; i < ordered.length; i++) {
      if (await entry(
            ordered[i].id.value,
            displayLanguages: displayLanguages,
            detailed: i == 0 && withDetail ? detailedSenses : 0,
          )
          case Ready(:final value)) {
        entries.add(value);
      }
    }
    if (entries.isEmpty) return const Unavailable('not-found');
    return Ready(
      HeadwordView(headword: headword, language: lang.tag, entries: entries),
    );
  }

  /// Completions of [prefix] for the search box.
  Future<Outcome<List<String>>> autocomplete(
    String prefix, {
    String? sourceLanguage,
    int limit = 8,
  }) async {
    final p = prefix.trim();
    if (p.isEmpty) return const Ready([]);
    final r = await _sdk.autocomplete(
      p,
      sourceLanguage: _language(sourceLanguage),
      limit: limit,
    );
    return switch (r) {
      Success(:final value) => Ready(value),
      Failure(:final error) => Failed(error.message),
    };
  }

  // --- Entry -----------------------------------------------------------------

  /// Most senses shown with translations and examples. Rare entries have
  /// 40 senses (English "bank"); the rest are listed by definition only.
  static const detailedSenses = 8;

  /// Corpus example sentences shown for a lexeme.
  static const lexemeExampleCount = 5;

  /// Everything the entry screen needs for [lexemeId]. Translations are in
  /// [displayLanguages] order (default Vietnamese, then English); indirect
  /// translations through English are included and labelled.
  Future<Outcome<EntryView>> entry(
    String lexemeId, {
    List<String> displayLanguages = const [
      Languages.translationTarget,
      Languages.pivot,
    ],
    int examplesPerSense = 2,
    int detailed = detailedSenses,
  }) async {
    final id = StableId.parse(lexemeId).valueOrNull;
    if (id == null) return const Unavailable('bad-id');
    final k = _sdk.knowledge;
    final lexeme = (await k.getLexeme(id)).valueOrNull;
    if (lexeme == null) return const Unavailable('not-found');
    final watch = Stopwatch()..start();
    final display = [
      for (final t in displayLanguages)
        if (_language(t) case final l?)
          if (l.language != lexeme.languageCode.language) l,
    ];
    final senses = (await k.getSenses(id)).valueOrNull ?? const <WordSense>[];
    final views = <SenseView>[];
    for (var i = 0; i < senses.length; i++) {
      final s = senses[i];
      final withDetail = i < detailed;
      views.add(
        SenseView(
          id: s.id.value,
          definition: s.definitionText,
          definitionLanguage: s.definitionLanguageCode.tag,
          translations: withDetail && display.isNotEmpty
              ? _translations(
                  await k.getTranslationsByLanguage(
                    id,
                    senseId: s.id,
                    languages: display,
                    includeIndirect: true,
                  ),
                )
              : const [],
          examples: withDetail
              ? await _examples(s.id, display, examplesPerSense)
              : const [],
        ),
      );
    }
    final general = display.isEmpty
        ? const <TranslationView>[]
        : _translations(
            await k.getTranslationsByLanguage(
              id,
              languages: display,
              includeIndirect: true,
            ),
          );
    final pronunciations =
        (await k.getPronunciations(id)).valueOrNull ?? const <Pronunciation>[];
    final forms = (await k.getForms(id)).valueOrNull ?? const <LexemeForm>[];
    final clips =
        (await k.getAudioClips(id)).valueOrNull ?? const <AudioClip>[];
    final pictures =
        (await k.getIllustrations(id)).valueOrNull ?? const <Illustration>[];
    // Corpus sentences (Tatoeba) are linked to the lexeme, not to a sense.
    final lexemeExamples = <ExampleView>[];
    if (detailed > 0) {
      final all =
          (await k.getExamplesOfLexeme(id)).valueOrNull ??
          const <ExampleSentence>[];
      lexemeExamples.addAll(
        await _exampleViews(
          all.where((e) => e.wordSenseId == null).take(lexemeExampleCount),
          display,
        ),
      );
    }
    final source = (await _sdk.attributionForLexeme(lexeme)).valueOrNull;
    _logger.log(
      LogEvent(
        LogLevel.debug,
        'entry',
        context: {'ms': watch.elapsedMilliseconds, 'senses': senses.length},
      ),
    );
    return Ready(
      EntryView(
        lexemeId: lexemeId,
        headword: lexeme.lemma,
        language: lexeme.languageCode.tag,
        partOfSpeech: lexeme.partOfSpeech,
        pronunciations: [
          for (final p in pronunciations) (ipa: p.ipa, region: p.region),
        ],
        forms: [
          for (final f in forms)
            if (f.kind != LexemeFormKind.lemma && f.formText != lexeme.lemma)
              (text: f.formText, kind: f.kind.name),
        ],
        senses: views,
        generalTranslations: general,
        examples: lexemeExamples,
        recordingCount: clips.length,
        illustrations: [
          for (final p in pictures)
            IllustrationView(
              bytes: p.bytes,
              mediaType: p.mediaType,
              credit: p.credit,
              license: p.licenseId,
            ),
        ],
        sourceName: source?.sourceName ?? '',
        sourceLicense: source?.licenseId ?? '',
        sourceText: source?.text ?? '',
      ),
    );
  }

  List<TranslationView> _translations(
    Result<List<TranslationEntry>, LkpError> r,
  ) {
    final seen = <String>{};
    return [
      for (final e in r.valueOrNull ?? const <TranslationEntry>[])
        if (seen.add(
          '${e.translation.targetLanguageCode.tag}|'
          '${e.translation.targetText}',
        ))
          TranslationView(
            text: e.translation.targetText,
            language: e.translation.targetLanguageCode.tag,
            isIndirect: e.isIndirect,
            via: e.viaSense?.definitionText,
          ),
    ];
  }

  Future<List<ExampleView>> _examples(
    StableId senseId,
    List<LanguageCode> display,
    int limit,
  ) async {
    final examples =
        (await _sdk.knowledge.getExamplesOfSense(senseId)).valueOrNull ??
        const <ExampleSentence>[];
    return _exampleViews(examples.take(limit), display);
  }

  Future<List<ExampleView>> _exampleViews(
    Iterable<ExampleSentence> examples,
    List<LanguageCode> display,
  ) async {
    final out = <ExampleView>[];
    for (final ex in examples) {
      final tr =
          (await _sdk.knowledge.getTranslationsOfExample(ex.id)).valueOrNull ??
          const <ExampleSentence>[];
      out.add(
        ExampleView(
          text: ex.text,
          language: ex.languageCode.tag,
          translations: [
            for (final t in tr)
              if (display.any((d) => d.language == t.languageCode.language))
                (text: t.text, language: t.languageCode.tag),
          ].take(2).toList(),
        ),
      );
    }
    return out;
  }

  // --- Interactive lookup ------------------------------------------------------

  /// Tokens of [text] in [languageTag]; multiword expressions are one token.
  Future<Outcome<List<TokenView>>> tokenize(
    String text,
    String languageTag,
  ) async {
    final lang = _language(languageTag);
    if (lang == null) return const Unavailable('bad-language');
    final r = await _sdk.tokenize(text, lang);
    return switch (r) {
      Success(:final value) => Ready([
        for (final t in value)
          TokenView(text: t.text, start: t.start, end: t.end),
      ]),
      Failure(:final error) => Failed(error.message),
    };
  }

  /// Looks up the token at [start]..[end] of [sentence] in [languageTag],
  /// with the sentence as context.
  Future<Outcome<LookupView>> lookupToken(
    String sentence,
    TokenView token,
    String languageTag,
  ) async {
    final lang = _language(languageTag);
    if (lang == null) return const Unavailable('bad-language');
    return Ready(
      LookupView(
        query: token.text,
        language: lang.tag,
        candidates: await _candidates(sentence, token, lang),
      ),
    );
  }

  /// Looks up a selected or shared [text]. With no [languageTag], every
  /// installed language is tried and the best match wins (risk R-26:
  /// guessing the language from its characters picked wrong ones).
  Future<Outcome<LookupView>> lookupText(
    String text, {
    String? languageTag,
  }) async {
    final clean = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final capped = clean.length > 200 ? clean.substring(0, 200) : clean;
    if (capped.isEmpty) return const Unavailable('empty');
    final languages = languageTag == null
        ? _likelyFirst(capped, _sdk.installedLanguages.toList())
        : [?_language(languageTag)];
    if (languages.isEmpty) return const Unavailable('bad-language');
    LookupView? best;
    var bestScore = -1;
    for (final lang in languages) {
      // The whole text is a word of this language, spelled exactly so:
      // no other language can score higher. Stopping here saves the other
      // languages' lookups (popup p95 in Notepad: 420 ms before, 310 after).
      if (bestScore >= _sureScore) break;
      final tokens = (await _sdk.tokenize(capped, lang)).valueOrNull;
      if (tokens == null || tokens.isEmpty) continue;
      final t = tokens.first;
      final token = TokenView(text: t.text, start: t.start, end: t.end);
      final candidates = await _candidates(capped, token, lang);
      if (candidates.isEmpty) continue;
      final score = _score(candidates.first, token.text, capped);
      if (score > bestScore) {
        bestScore = score;
        best = LookupView(
          query: token.text,
          language: lang.tag,
          candidates: candidates,
        );
      }
    }
    return best == null ? const Unavailable('no-entry') : Ready(best);
  }

  /// Looks up one common word per installed language, so the first hotkey
  /// lookup does not pay for cold pages and lazy setup (spike S1 finding 6:
  /// the first Haus took 618 ms, later ones 60 to 130 ms).
  Future<void> warmUp() async {
    for (final l in _sdk.installedLanguages) {
      final w = Languages.of(l.language)?.warmUpWord;
      if (w != null) await lookupText(w, languageTag: l.tag);
    }
  }

  /// Score of the whole text found as a lemma (or phrase) spelled exactly
  /// as given; see [_score].
  static const _sureScore = 10 + 3 * 2 + 1;

  /// Orders [languages] so the likely one is tried first; the order only
  /// saves time, every language is still tried until one is sure (R-26).
  static List<LanguageCode> _likelyFirst(
    String text,
    List<LanguageCode> languages,
  ) {
    final guess = Languages.guess(text, [
      for (final l in languages) l.language,
    ]);
    return [
      for (final l in languages)
        if (l.language == guess) l,
      for (final l in languages)
        if (l.language != guess) l,
    ];
  }

  /// Ranks a language's best candidate: the whole text matched as a lemma
  /// beats a part of it; derived matches rank lower.
  static int _score(CandidateView c, String token, String text) {
    final kind = switch (c.matchKind) {
      'multiword' || 'exactLemma' || 'separableVerb' => 3,
      'inflectedForm' => 2,
      _ => 1,
    };
    final whole = token.length == text.length ? 10 : 0;
    final exactCase = c.lemma == token ? 1 : 0;
    return whole + kind * 2 + exactCase;
  }

  Future<List<CandidateView>> _candidates(
    String sentence,
    TokenView token,
    LanguageCode lang,
  ) async {
    final t = Token(
      text: token.text,
      start: token.start,
      end: token.end,
      language: lang,
    );
    final ctx = LookupContext(
      token: t,
      surroundingText: sentence,
      sourceLanguage: lang,
      kind: LookupContextKind.example,
    );
    final r = (await _sdk.lookupToken(t, sentence, lang, ctx)).valueOrNull;
    if (r == null) return const [];
    return [
      for (final c in r.candidates)
        CandidateView(
          lexemeId: c.lexeme.id.value,
          lemma: c.lexeme.lemma,
          partOfSpeech: c.lexeme.partOfSpeech,
          matchKind: c.matchKind.name,
          firstDefinition: c.senses.isEmpty
              ? ''
              : c.senses.first.definitionText,
          senseCount: c.senses.length,
        ),
    ];
  }
  // --- Credits -------------------------------------------------------------------

  /// Every data source of the open packs, with their licenses (A-14), and
  /// the license texts that must ship in full for them.
  Future<Outcome<({List<CreditView> sources, List<LicenseTextView> texts})>>
  credits() async {
    final r = await _sdk.dataSources();
    switch (r) {
      case Success(:final value):
        return Ready((
          sources: [
            for (final s in value)
              CreditView(
                name: s.name,
                version: s.version,
                kind: s.kind,
                licenseId: s.licenseId,
                licenseUrl: s.licenseUrl,
                attribution: s.attribution,
                sourceUrl: s.sourceUrl,
                packIds: s.packIds,
              ),
          ],
          texts: [
            for (final t in requiredLicenseTexts(value))
              LicenseTextView(title: t.title, text: t.text),
          ],
        ));
      case Failure(:final error):
        _logger.log(LogEvent.fromError(error, level: LogLevel.warning));
        return Failed(error.message);
    }
  }

  LanguageCode? _language(String? tag) =>
      tag == null ? null : LanguageCode.parse(tag).valueOrNull;

  Future<void> close() async {
    await _sdk.close();
  }
}
