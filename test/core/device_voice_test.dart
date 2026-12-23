import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:quicklookup/core/speech/device_voice.dart';

import '../support/fakes.dart';

void main() {
  final en = LanguageCode('en');
  final zh = LanguageCode('zh');

  test('speaks with the mapped locale when a voice exists', () async {
    final engine = FakeVoiceEngine(available: {'en-US'});
    final r = await DeviceVoice(engine).speak('house', en);
    expect(r.isSuccess, isTrue);
    expect(engine.languagesSet, ['en-US']);
    expect(engine.spoken, ['house']);
  });

  test('a missing voice is a failure, not silence (spike S7)', () async {
    final engine = FakeVoiceEngine(available: {'en-US'});
    final r = await DeviceVoice(engine).speak('你好', zh);
    expect(r.errorOrNull, isA<ProviderUnavailableError>());
    expect(r.errorOrNull!.message, 'no-voice:zh');
    expect(engine.spoken, isEmpty);
  });

  test(
    'an engine that cannot tell availability relies on setLanguage',
    () async {
      final engine = FakeVoiceEngine();
      final r = await DeviceVoice(engine).speak('Haus', LanguageCode('de'));
      expect(r.isSuccess, isTrue);
      expect(engine.languagesSet, ['de-DE']);
    },
  );

  test('an engine exception becomes a failure', () async {
    final engine = FakeVoiceEngine(available: {'en-US'}, throwOnSpeak: true);
    final r = await DeviceVoice(engine).speak('house', en);
    expect(r.errorOrNull, isA<ProviderUnavailableError>());
  });

  test('canSpeak reflects availability and defaults to true', () async {
    expect(
      await DeviceVoice(FakeVoiceEngine(available: {})).canSpeak('x', en),
      isFalse,
    );
    expect(await DeviceVoice(FakeVoiceEngine()).canSpeak('x', en), isTrue);
  });

  test('listVoices returns the engine voices of the language', () async {
    final voices = await DeviceVoice(
      FakeVoiceEngine(available: {'en-US', 'vi-VN'}),
    ).listVoices(en);
    expect(voices.map((v) => v.name), ['voice-en-US']);
  });

  test('listVoices is empty when the language has no voice', () async {
    expect(
      await DeviceVoice(FakeVoiceEngine(available: {'en-US'})).listVoices(zh),
      isEmpty,
    );
  });

  test(
    'listVoices offers the default voice when the engine cannot list',
    () async {
      final voices = await DeviceVoice(FakeVoiceEngine()).listVoices(zh);
      expect(voices.single.id, 'default');
    },
  );

  test('unknown languages fall back to their own tag', () {
    expect(DeviceVoice.localeFor(LanguageCode('fr')), 'fr');
  });
}
