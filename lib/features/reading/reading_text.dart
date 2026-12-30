/// Text helpers of the reading mode. Pure functions, no dictionary access.
library;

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

final _cjk = RegExp(r'[\u3400-\u4DBF\u4E00-\u9FFF\uF900-\uFAFF]');
final _vietnamese = RegExp(
  r'[ăâđêôơưĂÂĐÊÔƠƯàáảãạằắẳẵặầấẩẫậèéẻẽẹềếểễệìíỉĩịòóỏõọồốổỗộờớởỡợùúủũụừứửữựỳýỷỹỵ]',
  caseSensitive: false,
);
final _german = RegExp('[äöüßÄÖÜ]');
final _germanWords = RegExp(
  r'\b(der|die|das|und|ist|nicht|ein|eine|ich|mit|auf|für|zu)\b',
  caseSensitive: false,
);

/// A guess at the language of [text] among [installed] (BCP 47 tags):
/// Chinese characters, Vietnamese letters, German letters or common German
/// words, else English. The user can always change it; this only picks the
/// starting choice. Null when nothing installed fits.
String? guessLanguage(String text, List<String> installed) {
  String? pick(String tag) => installed.contains(tag) ? tag : null;
  final sample = text.length > 2000 ? text.substring(0, 2000) : text;
  final cjk = _cjk.allMatches(sample).length;
  final letters = RegExp(r'\p{L}', unicode: true).allMatches(sample).length;
  if (letters > 0 && cjk * 3 >= letters) return pick('zh') ?? _first(installed);
  if (_vietnamese.allMatches(sample).length >= 2) {
    return pick('vi') ?? _first(installed);
  }
  if (_german.hasMatch(sample) || _germanWords.allMatches(sample).length >= 2) {
    return pick('de') ?? pick('en') ?? _first(installed);
  }
  return pick('en') ?? _first(installed);
}

String? _first(List<String> installed) =>
    installed.isEmpty ? null : installed.first;
