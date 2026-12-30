import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/features/reading/reading_text.dart';

List<String> _sentences(String text) => [
  for (final s in splitSentences(text)) s.of(text),
];

void main() {
  group('splitSentences', () {
    test('sentence ends followed by spaces', () {
      expect(_sentences('I looked it up. It was easy! Was it?  Yes'), [
        'I looked it up.',
        'It was easy!',
        'Was it?',
        'Yes',
      ]);
    });

    test('closing quotes stay with their sentence', () {
      expect(_sentences('He said "go home." Then he left.'), [
        'He said "go home."',
        'Then he left.',
      ]);
    });

    test('a dot inside a number or a word does not split', () {
      expect(_sentences('It costs 3.50 euros at example.com today.'), [
        'It costs 3.50 euros at example.com today.',
      ]);
    });

    test('Chinese full stops split without spaces', () {
      expect(_sentences('我学习中文。你呢？好！'), ['我学习中文。', '你呢？', '好！']);
    });

    test('line breaks split; blank lines and spaces are dropped', () {
      expect(_sentences('  Title\n\nFirst line\r\nSecond line  \n'), [
        'Title',
        'First line',
        'Second line',
      ]);
    });

    test('ranges point into the original text', () {
      const text = 'One. Two.';
      expect(splitSentences(text), const [
        SentenceRange(0, 4),
        SentenceRange(5, 9),
      ]);
    });

    test('empty and blank text has no sentence', () {
      expect(splitSentences(''), isEmpty);
      expect(splitSentences(' \n\t '), isEmpty);
    });
  });

  group('guessLanguage', () {
    const all = ['de', 'en', 'vi', 'zh'];

    test('one guess per script', () {
      expect(guessLanguage('The house is near the river.', all), 'en');
      expect(guessLanguage('Tôi đang học tiếng Anh ở nhà.', all), 'vi');
      expect(guessLanguage('Ich wohne in einem großen Haus.', all), 'de');
      expect(guessLanguage('Das ist nicht mein Auto und', all), 'de');
      expect(guessLanguage('我在学习中文。', all), 'zh');
    });

    test('a few Chinese words in English text stay English', () {
      expect(
        guessLanguage('The word 学习 means to study in Chinese.', all),
        'en',
      );
    });

    test('only installed languages are chosen', () {
      expect(guessLanguage('Tôi đang học ở nhà.', ['en']), 'en');
      expect(guessLanguage('Ich wohne im Haus und mit dir.', ['vi']), 'vi');
      expect(guessLanguage('anything', const []), isNull);
    });
  });
}
