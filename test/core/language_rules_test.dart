import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/datasets/language_rules.dart';
import 'package:quicklookup/core/datasets/pack_delivery.dart';

const _in = DeliveryState(DeliveryStatus.installed);
const _out = DeliveryState(DeliveryStatus.notInstalled);

void main() {
  test('installing German also installs English when it is missing', () {
    expect(LanguageRules.packsToInstall('de', {'lang_en': _out}), [
      'lang_de',
      'lang_en',
    ]);
    expect(LanguageRules.packsToInstall('de', {'lang_en': _in}), ['lang_de']);
  });

  test('packs missing from the build are never requested', () {
    const notInBuild = DeliveryState(DeliveryStatus.notInBuild);
    expect(LanguageRules.packsToInstall('zh', {'lang_en': notInBuild}), [
      'lang_zh',
    ]);
    expect(
      LanguageRules.packsToInstall('vi', {
        'audio_vi': notInBuild,
      }, withAudio: true),
      ['lang_vi'],
    );
  });

  test('audio is installed only on request', () {
    expect(LanguageRules.packsToInstall('vi', const {}), ['lang_vi']);
    expect(LanguageRules.packsToInstall('vi', const {}, withAudio: true), [
      'lang_vi',
      'audio_vi',
    ]);
    expect(
      LanguageRules.packsToInstall('vi', {'lang_vi': _in}, withAudio: true),
      ['audio_vi'],
    );
  });

  test('English cannot be removed while German or Chinese is installed', () {
    expect(
      LanguageRules.removalBlocker('en', {'lang_zh': _in}),
      'needed-by:zh',
    );
    expect(LanguageRules.removalBlocker('en', {'lang_zh': _out}), isNull);
    expect(LanguageRules.removalBlocker('vi', {'lang_zh': _in}), isNull);
  });

  test('repair maps damaged pack ids to their asset packs once', () {
    expect(LanguageRules.repairPacks(['de-core', 'de-ext', 'de-audio']), [
      'audio_de',
      'lang_de',
    ]);
  });

  test('assetPackOf follows the ADR 0004 layout', () {
    expect(assetPackOf('en-core'), 'lang_en');
    expect(assetPackOf('en-media'), 'lang_en');
    expect(assetPackOf('zh-audio'), 'audio_zh');
  });

  test('installedSetChanged detects installs and removals only', () {
    expect(LanguageRules.installedSetChanged(null, {'lang_vi': _in}), isTrue);
    expect(
      LanguageRules.installedSetChanged({'lang_vi': _in}, {'lang_vi': _in}),
      isFalse,
    );
    expect(
      LanguageRules.installedSetChanged(
        {'lang_vi': _in},
        {
          'lang_vi': _in,
          'lang_de': const DeliveryState(DeliveryStatus.downloading),
        },
      ),
      isFalse,
    );
    expect(
      LanguageRules.installedSetChanged({'lang_vi': _in}, {'lang_vi': _out}),
      isTrue,
    );
  });

  test('Play status codes map to delivery states', () {
    expect(DeliveryState.statusOf(4), DeliveryStatus.installed);
    expect(DeliveryState.statusOf(7), DeliveryStatus.waitingForWifi);
    expect(DeliveryState.statusOf(8), DeliveryStatus.notInstalled);
    expect(DeliveryState.statusOf(99), DeliveryStatus.unknown);
  });
}
