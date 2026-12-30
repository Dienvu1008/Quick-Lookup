import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/platform/ocr.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ocrTextForReading', () {
    test('lines of a paragraph become one line', () {
      expect(
        ocrTextForReading(
          'Rivers shape the land\naround them. Over many\nyears.',
        ),
        'Rivers shape the land around them. Over many years.',
      );
    });

    test('a word hyphenated at a line end is joined', () {
      expect(ocrTextForReading('a beau-\ntiful day'), 'a beautiful day');
      expect(
        ocrTextForReading('well-\nKnown'),
        'well- Known',
        reason: 'only lower case on both sides is a line-end hyphen',
      );
    });

    test('empty lines stay paragraph breaks', () {
      expect(ocrTextForReading('One\ntwo\n\n  \nThree'), 'One two\n\nThree');
    });

    test('spaces between Chinese characters are removed', () {
      expect(ocrTextForReading('我 学 习 中 文 。'), '我学习中文。');
      expect(
        ocrTextForReading('学 习 English 单 词'),
        '学习 English 单词',
        reason: 'spaces next to Latin text stay',
      );
    });
  });

  group('ocrLanguageFor', () {
    const installed = ['en-US', 'de-DE', 'zh-Hans-CN', 'vi'];

    test('a dictionary language finds its OCR language', () {
      expect(ocrLanguageFor('en', installed), 'en-US');
      expect(ocrLanguageFor('de', installed), 'de-DE');
      expect(ocrLanguageFor('vi', installed), 'vi');
      expect(ocrLanguageFor('zh', installed), 'zh-Hans-CN');
    });

    test('a language without OCR gives null', () {
      expect(ocrLanguageFor('fr', installed), isNull);
      expect(ocrLanguageFor('en', const []), isNull);
      expect(ocrLanguageFor('e', installed), isNull);
    });
  });

  group('WindowsTextRecognizer over the channel', () {
    const channel = MethodChannel('ql/ocr-test');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    late Object? Function(MethodCall) reply;

    setUp(() {
      calls.clear();
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return reply(call);
      });
    });
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('recognize sends the bytes and language, reads the text', () async {
      reply = (_) => {'text': 'hello', 'language': 'en-US'};
      final r = await WindowsTextRecognizer(
        channel,
      ).recognize(Uint8List.fromList([1, 2, 3]), language: 'en-US');
      expect(r, isA<OcrText>());
      expect((r as OcrText).text, 'hello');
      expect(r.language, 'en-US');
      final args = calls.single.arguments as Map;
      expect(args['bytes'], [1, 2, 3]);
      expect(args['language'], 'en-US');
    });

    test('no language key when none is asked for', () async {
      reply = (_) => {'text': '', 'language': 'en-US'};
      await WindowsTextRecognizer(channel).recognize(Uint8List(1));
      expect((calls.single.arguments as Map).containsKey('language'), isFalse);
    });

    test('native error codes become failures', () async {
      reply = (_) => throw PlatformException(code: 'no-language');
      final r = await WindowsTextRecognizer(channel).recognize(Uint8List(1));
      expect((r as OcrFailure).reason, 'no-language');
    });

    test('languages and clipboard image', () async {
      reply = (call) => switch (call.method) {
        'languages' => ['en-US', 'vi'],
        'clipboardImage' => Uint8List.fromList([66, 77]),
        _ => null,
      };
      final ocr = WindowsTextRecognizer(channel);
      expect(await ocr.languages(), ['en-US', 'vi']);
      expect(await ocr.clipboardImage(), [66, 77]);
    });

    test('a missing native side is not an exception', () async {
      final ocr = WindowsTextRecognizer(const MethodChannel('ql/none'));
      expect(await ocr.languages(), isEmpty);
      expect(await ocr.clipboardImage(), isNull);
      expect(
        ((await ocr.recognize(Uint8List(1))) as OcrFailure).reason,
        'unsupported',
      );
    });
  });
}
