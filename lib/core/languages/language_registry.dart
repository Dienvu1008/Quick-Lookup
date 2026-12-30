/// What the app knows about each dictionary language, in one place, so a
/// new language is added here and in the UI strings only (roadmap Phase 04
/// acceptance). Whether a language is *usable* is decided by the installed
/// packs at run time, never by this list (ADR 0010).
library;

enum Script { latin, han, kana, hangul }

final class LanguageInfo {
  const LanguageInfo({
    required this.tag,
    required this.script,
    required this.ttsLocale,
    required this.inDataset,
    this.throughEnglish = false,
    this.warmUpWord,
    this.letters,
    this.commonWords = const [],
  });

  /// BCP 47 primary language subtag, as the SDK's `LanguageCode.language`.
  final String tag;
  final Script script;

  /// Locale asked from the device voice.
  final String ttsLocale;

  /// The current Dataset_Release (2026.12.18) has packs for it. A language
  /// with `false` is prepared (detection, voice, names) but not offered.
  final bool inDataset;

  /// Its Vietnamese translations go through English senses, so English is
  /// installed with it (ADR 0004).
  final bool throughEnglish;

  /// A common word looked up once at start to warm the caches.
  final String? warmUpWord;

  /// Letters that mark a text as this language (Latin script only).
  final RegExp? letters;

  /// Frequent short words that mark a text as this language.
  final List<String> commonWords;
}

abstract final class Languages {
  /// The language translations are shown in first (OQ-2: Vietnamese
  /// speakers); English is the second display language and the pivot.
  static const translationTarget = 'vi';
  static const pivot = 'en';

  static final all = <LanguageInfo>[
    const LanguageInfo(
      tag: 'en',
      script: Script.latin,
      ttsLocale: 'en-US',
      inDataset: true,
      warmUpWord: 'house',
    ),
    LanguageInfo(
      tag: 'vi',
      script: Script.latin,
      ttsLocale: 'vi-VN',
      inDataset: true,
      warmUpWord: 'nhà',
      letters: RegExp(
        // Only letters French and German do not use, so that "café" or
        // "très" never reads as Vietnamese.
        '[ăđơưạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹĩũ]',
        caseSensitive: false,
      ),
    ),
    LanguageInfo(
      tag: 'de',
      script: Script.latin,
      ttsLocale: 'de-DE',
      inDataset: true,
      throughEnglish: true,
      warmUpWord: 'Haus',
      letters: RegExp('[äöüß]', caseSensitive: false),
      commonWords: const [
        'der', 'die', 'das', 'und', 'ist', 'nicht', 'ein', 'eine', 'ich', //
        'mit', 'auf', 'für', 'zu',
      ],
    ),
    const LanguageInfo(
      tag: 'zh',
      script: Script.han,
      ttsLocale: 'zh-CN',
      inDataset: true,
      throughEnglish: true,
      warmUpWord: '学习',
    ),
    // Prepared for Phase 04; no Dataset_Release has packs for them yet.
    LanguageInfo(
      tag: 'fr',
      script: Script.latin,
      ttsLocale: 'fr-FR',
      inDataset: false,
      throughEnglish: true,
      letters: RegExp('[àâçèéêëîïôûùüÿœæ]', caseSensitive: false),
      commonWords: const [
        'le', 'la', 'les', 'des', 'est', 'et', 'une', 'du', 'que', 'pas', //
        'pour', 'dans',
      ],
    ),
    const LanguageInfo(
      tag: 'ja',
      script: Script.kana,
      ttsLocale: 'ja-JP',
      inDataset: false,
      throughEnglish: true,
    ),
    const LanguageInfo(
      tag: 'ko',
      script: Script.hangul,
      ttsLocale: 'ko-KR',
      inDataset: false,
      throughEnglish: true,
    ),
  ];

  static LanguageInfo? of(String tag) {
    final base = tag.split('-').first.toLowerCase();
    for (final l in all) {
      if (l.tag == base) return l;
    }
    return null;
  }

  /// Languages of the current dataset, in registry order.
  static List<LanguageInfo> get inDataset => [
    for (final l in all)
      if (l.inDataset) l,
  ];

  static final _han = RegExp(r'[\u3400-\u4DBF\u4E00-\u9FFF\uF900-\uFAFF]');
  static final _kana = RegExp(r'[\u3040-\u30FF\u31F0-\u31FF]');
  static final _hangul = RegExp(r'[\uAC00-\uD7AF\u1100-\u11FF\u3130-\u318F]');
  static final _letter = RegExp(r'\p{L}', unicode: true);
  static final _word = RegExp(r'\p{L}+', unicode: true);

  /// The likely language of [text] by script, special letters and common
  /// words: Hangul is Korean; kana is Japanese; mostly Han is Chinese; then
  /// Vietnamese, German or French letters or words; else English. Only a
  /// language in [candidates] is returned: a guess that is not installed
  /// falls back to English for Latin-script and German text, then to the
  /// first candidate. Null when [candidates] is empty.
  static String? guess(String text, Iterable<String> candidates) {
    final have = candidates.toList();
    if (have.isEmpty) return null;
    String? pick(String tag) => have.contains(tag) ? tag : null;
    final sample = text.length > 2000 ? text.substring(0, 2000) : text;
    final letters = _letter.allMatches(sample).length;
    if (letters == 0) return pick(pivot) ?? have.first;
    final han = _han.allMatches(sample).length;
    final kana = _kana.allMatches(sample).length;
    final hangul = _hangul.allMatches(sample).length;
    if (hangul * 3 >= letters) return pick('ko') ?? have.first;
    if (kana > 0 && (kana + han) * 3 >= letters) {
      return pick('ja') ?? pick('zh') ?? have.first;
    }
    if (han * 3 >= letters) return pick('zh') ?? have.first;

    final words = [
      for (final m in _word.allMatches(sample)) m.group(0)!.toLowerCase(),
    ];
    for (final l in all) {
      if (l.script != Script.latin || l.tag == pivot) continue;
      final byLetters = l.letters?.allMatches(sample).length ?? 0;
      final byWords = words.where(l.commonWords.contains).length;
      final sure = byLetters >= 1 || byWords >= 2;
      if (sure) return pick(l.tag) ?? pick(pivot) ?? have.first;
    }
    return pick(pivot) ?? have.first;
  }
}
