import '../../core/languages/language_registry.dart';
import '../../core/sdk/lookup_gateway.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/views.dart';

/// One sentence of a passage with its tokens; offsets are relative to the
/// sentence.
final class PassageSentence {
  const PassageSentence(this.text, this.tokens);
  final String text;
  final List<TokenView> tokens;
}

/// A word of a passage, before it is looked up: its first occurrence and
/// how often it occurs.
final class PassageWord {
  const PassageWord({
    required this.key,
    required this.text,
    required this.sentenceIndex,
    required this.token,
    required this.count,
  });

  /// Case-folded form that identifies repeats ("The" and "the" are one).
  final String key;

  /// The spelling at the first occurrence.
  final String text;
  final int sentenceIndex;
  final TokenView token;
  final int count;
}

final _letter = RegExp(r'\p{L}', unicode: true);

/// The distinct words of [sentences], in order of first occurrence.
/// Tokens without a letter (numbers, symbols) are left out. Repeats are
/// counted case-insensitively, except in Chinese, which has no case.
/// At most [limit] words.
List<PassageWord> passageWords(
  List<PassageSentence> sentences, {
  int limit = 300,
}) {
  final order = <String>[];
  final first = <String, (int, TokenView)>{};
  final counts = <String, int>{};
  for (var i = 0; i < sentences.length; i++) {
    for (final t in sentences[i].tokens) {
      if (!_letter.hasMatch(t.text)) continue;
      final key = t.text.toLowerCase();
      counts[key] = (counts[key] ?? 0) + 1;
      if (!first.containsKey(key)) {
        first[key] = (i, t);
        order.add(key);
      }
    }
  }
  return [
    for (final key in order.take(limit))
      PassageWord(
        key: key,
        text: first[key]!.$2.text,
        sentenceIndex: first[key]!.$1,
        token: first[key]!.$2,
        count: counts[key]!,
      ),
  ];
}

/// The dictionary side of a passage word: the best lookup candidate in the
/// word's sentence, its first sense (what "save" stores) and its Vietnamese
/// translation. [lexemeId] is null when the dictionary has no entry.
final class ResolvedWord {
  const ResolvedWord({
    required this.word,
    required this.sentence,
    this.lexemeId,
    this.lemma,
    this.partOfSpeech,
    this.definition,
    this.vietnamese,
    this.senseId,
  });

  final PassageWord word;

  /// The sentence of the first occurrence, as context.
  final String sentence;
  final String? lexemeId;
  final String? lemma;
  final String? partOfSpeech;
  final String? definition;
  final String? vietnamese;
  final String? senseId;

  bool get found => lexemeId != null;

  /// Something that can be saved: an entry with at least one sense.
  bool get savable => senseId != null;
}

/// Looks up [word] in its sentence with the SDK and reads the first sense
/// of the best candidate. Never throws; a word the dictionary does not know
/// comes back with `found == false`.
Future<ResolvedWord> resolvePassageWord(
  LookupGateway gateway,
  List<PassageSentence> sentences,
  PassageWord word,
  String language,
) async {
  final sentence = sentences[word.sentenceIndex].text;
  final notFound = ResolvedWord(word: word, sentence: sentence);
  try {
    final r = await gateway.lookupToken(sentence, word.token, language);
    final candidates = switch (r) {
      Ready(:final value) => value.candidates,
      _ => const <CandidateView>[],
    };
    if (candidates.isEmpty) return notFound;
    final c = candidates.first;
    String? senseId;
    String? vietnamese;
    if (await gateway.entry(c.lexemeId, detailed: 0) case Ready(:final value)) {
      senseId = value.senses.isEmpty ? null : value.senses.first.id;
      final vi = [
        for (final t in value.generalTranslations)
          if (t.language == Languages.translationTarget) t.text,
      ];
      if (vi.isNotEmpty && language != Languages.translationTarget) {
        vietnamese = vi.take(4).join(', ');
      }
    }
    return ResolvedWord(
      word: word,
      sentence: sentence,
      lexemeId: c.lexemeId,
      lemma: c.lemma,
      partOfSpeech: c.partOfSpeech,
      definition: c.firstDefinition,
      vietnamese: vietnamese,
      senseId: senseId,
    );
  } catch (_) {
    return notFound;
  }
}

/// What saving several passage words did.
final class SaveSummary {
  const SaveSummary({
    required this.saved,
    required this.alreadySaved,
    required this.unavailable,
  });
  final int saved;
  final int alreadySaved;
  final int unavailable;
}
