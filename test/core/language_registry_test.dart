import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/datasets/language_rules.dart';
import 'package:quicklookup/core/datasets/pack_delivery.dart';
import 'package:quicklookup/core/languages/language_registry.dart';
import 'package:quicklookup/core/speech/device_voice.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart' show LanguageCode;

void main() {
  const all = ['en', 'vi', 'de', 'zh', 'fr', 'ja', 'ko'];

  test('the dataset languages are exactly en, vi, de, zh', () {
    expect(
      [for (final l in Languages.inDataset) l.tag],
      ['en', 'vi', 'de', 'zh'],
    );
    expect(
      [for (final p in dictionaryLanguages) p.language],
      ['en', 'vi', 'de', 'zh'],
    );
  });

  test('prepared languages are not offered as dictionary languages', () {
    for (final tag in ['fr', 'ja', 'ko']) {
      expect(Languages.of(tag)!.inDataset, isFalse, reason: tag);
    }
  });

  test('lookup by primary subtag', () {
    expect(Languages.of('en-US')!.tag, 'en');
    expect(Languages.of('zh-Hans')!.tag, 'zh');
    expect(Languages.of('xx'), isNull);
  });

  test('voice locales and the English rule come from the registry', () {
    expect(DeviceVoice.localeFor(LanguageCode('vi')), 'vi-VN');
    expect(DeviceVoice.localeFor(LanguageCode('ko')), 'ko-KR');
    expect(LanguageRules.needsEnglish, {'de', 'zh', 'fr', 'ja', 'ko'});
  });

  group('guess', () {
    test('one guess per language', () {
      expect(Languages.guess('The house is near the river.', all), 'en');
      expect(Languages.guess('Tôi ở nhà.', all), 'vi');
      expect(Languages.guess('Ich wohne in einem großen Haus.', all), 'de');
      expect(Languages.guess('Das ist nicht mein Auto', all), 'de');
      expect(Languages.guess('我在学习中文。', all), 'zh');
      expect(Languages.guess('Le café est très bon.', all), 'fr');
      expect(Languages.guess('私は日本語を勉強しています。', all), 'ja');
      expect(Languages.guess('저는 한국어를 공부합니다.', all), 'ko');
    });

    test('French accents are not Vietnamese', () {
      expect(Languages.guess('à la très belle école', all), 'fr');
    });

    test('a guess that is not installed falls back', () {
      const dataset = ['de', 'en', 'vi', 'zh'];
      expect(
        Languages.guess('Le café est très bon et pas cher.', dataset),
        'en',
      );
      expect(Languages.guess('私は日本語を勉強しています。', dataset), 'zh');
      expect(Languages.guess('저는 한국어를 공부합니다.', ['en']), 'en');
      expect(Languages.guess('anything', const []), isNull);
      expect(Languages.guess('123 456', ['vi']), 'vi');
    });
  });
}
