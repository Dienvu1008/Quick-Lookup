import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/sdk/lookup_gateway.dart';
import 'package:quicklookup/core/sdk/outcome.dart';
import 'package:quicklookup/core/speech/device_voice.dart';

import '../support/fakes.dart';
import '../support/sample_packs.dart';

/// Pronunciation through the real SDK provider chain: recordings of an audio
/// pack first, the device voice otherwise (acceptance A-05).
void main() {
  late SampleBundle bundle;
  late FakeVoiceEngine engine;
  late FakeClipPlayer clips;

  Future<LookupGateway> open({Set<String>? voices}) async {
    engine = FakeVoiceEngine(available: voices);
    clips = FakeClipPlayer();
    final outcome = await LookupGateway.open(
      packDirectory: bundle.packs,
      dataDirectory: bundle.data,
      appVersion: 'test',
      speech: SpeechSetup(voice: DeviceVoice(engine), playClip: clips.play),
    );
    final gw = (outcome as Ready<LookupGateway>).value;
    addTearDown(gw.close);
    return gw;
  }

  setUp(() async => bundle = await SampleBundle.create(audio: true));
  tearDown(() => bundle.dispose());

  test('the audio pack opens with the dictionary packs', () async {
    final gw = await open(voices: {'en-US'});
    expect(gw.status.packs.map((p) => p.packId), contains('en-audio'));
    expect(gw.status.problems, isEmpty);
  });

  test('a word with a recording plays the recording', () async {
    final gw = await open(voices: {'en-US'});
    final r = await gw.pronounce('house', 'en');
    expect(r, isA<Ready<PronunciationSource>>());
    expect((r as Ready).value, PronunciationSource.recording);
    expect(clips.played.single.mediaAssetId, SampleBundle.houseClipId);
    expect(engine.spoken, isEmpty);
  });

  test('a word without a recording uses the device voice', () async {
    final gw = await open(voices: {'en-US'});
    final r = await gw.pronounce('look', 'en');
    expect((r as Ready).value, PronunciationSource.deviceVoice);
    expect(engine.spoken, ['look']);
    expect(clips.played, isEmpty);
  });

  test('no voice for the language is reported as unavailable', () async {
    final gw = await open(voices: {'en-US'});
    final r = await gw.pronounce('nhà', 'vi');
    expect(r, isA<Unavailable<PronunciationSource>>());
    expect((r as Unavailable).reason, 'no-voice');
  });

  test('a malformed language tag is rejected before the SDK', () async {
    final gw = await open(voices: {'en-US'});
    final r = await gw.pronounce('house', 'bad_tag!');
    expect((r as Unavailable).reason, 'bad-language');
  });
}
