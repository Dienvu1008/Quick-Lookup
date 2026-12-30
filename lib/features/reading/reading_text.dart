/// Text helpers of the reading mode. Pure functions, no dictionary access.
library;

import '../../core/languages/language_registry.dart';

/// The most characters read at once. Longer text is cut at this point, so
/// that tokenizing stays fast on a phone.
const readingTextLimit = 20000;

/// One sentence of a text: [start]..[end] in the text, trimmed of the
/// surrounding white space.
final class SentenceRange {
  const SentenceRange(this.start, this.end);
  final int start;
  final int end;

  String of(String text) => text.substring(start, end);

  @override
  bool operator ==(Object other) =>
      other is SentenceRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'SentenceRange($start, $end)';
}

final _sentenceEnd = RegExp(r'[.!?…]+["”’)\]]*(?=\s)|[。！？]+|\n\s*\n|\n');

/// Splits [text] into sentences: after `.`, `!`, `?` or `…` followed by
/// white space (closing quotes and brackets stay with the sentence), after
/// the Chinese `。！？`, and at line breaks. Empty pieces are dropped.
/// Abbreviations such as "Dr." are split too; the lookup then misses only
/// that context, never a word.
List<SentenceRange> splitSentences(String text) {
  final out = <SentenceRange>[];
  var from = 0;
  void add(int end) {
    var s = from;
    var e = end;
    while (s < e && _isSpace(text.codeUnitAt(s))) {
      s++;
    }
    while (e > s && _isSpace(text.codeUnitAt(e - 1))) {
      e--;
    }
    if (e > s) out.add(SentenceRange(s, e));
  }

  for (final m in _sentenceEnd.allMatches(text)) {
    add(m.end);
    from = m.end;
  }
  add(text.length);
  return out;
}

bool _isSpace(int c) =>
    c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D || c == 0x3000;

/// A guess at the language of [text] among [installed] (BCP 47 tags); the
/// user can always change it. Null when nothing is installed. See
/// [Languages.guess].
String? guessLanguage(String text, List<String> installed) =>
    Languages.guess(text, installed);
