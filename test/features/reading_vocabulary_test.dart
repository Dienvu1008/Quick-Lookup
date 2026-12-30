import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/sdk/views.dart';
import 'package:quicklookup/features/reading/reading_vocabulary.dart';

/// Tokens of [text] split at spaces and punctuation, as test input.
PassageSentence _sentence(String text) {
  final tokens = <TokenView>[];
  for (final m in RegExp(r'[\p{L}\p{N}]+', unicode: true).allMatches(text)) {
    tokens.add(TokenView(text: m.group(0)!, start: m.start, end: m.end));
  }
  return PassageSentence(text, tokens);
}

void main() {
  test('distinct words in order of first occurrence, with counts', () {
    final words = passageWords([
      _sentence('The house is near the river.'),
      _sentence('The river is wide.'),
    ]);
    expect(
      [for (final w in words) w.key],
      ['the', 'house', 'is', 'near', 'river', 'wide'],
    );
    final the = words.first;
    expect(the.text, 'The', reason: 'first spelling is kept');
    expect(the.count, 3);
    expect(the.sentenceIndex, 0);
    expect(words.firstWhere((w) => w.key == 'river').count, 2);
    expect(words.firstWhere((w) => w.key == 'wide').sentenceIndex, 1);
  });

  test('numbers and symbols are not words', () {
    final words = passageWords([_sentence('In 2026 it costs 30 euros.')]);
    expect([for (final w in words) w.key], ['in', 'it', 'costs', 'euros']);
  });

  test('Chinese tokens are kept as they are', () {
    const s = PassageSentence('我学习中文', [
      TokenView(text: '我', start: 0, end: 1),
      TokenView(text: '学习', start: 1, end: 3),
      TokenView(text: '中文', start: 3, end: 5),
    ]);
    expect(
      [
        for (final w in passageWords([s])) w.key,
      ],
      ['我', '学习', '中文'],
    );
  });

  test('the list stops at the limit', () {
    final words = passageWords([
      _sentence('one two three four five'),
    ], limit: 3);
    expect(words, hasLength(3));
  });
}
