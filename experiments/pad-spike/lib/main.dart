// Spike S3 (Play Asset Delivery + SQLite packs) and S7 (recorded audio + TTS).
// Runs automatically on launch and logs every step with the prefix "SPIKE:".
import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:path_provider/path_provider.dart';

const _pad = MethodChannel('ql/pad');
final _lines = ValueNotifier<List<String>>([]);

void log(String s) {
  final line = '${DateTime.now().toIso8601String().substring(11, 23)} $s';
  debugPrint('SPIKE: $line');
  _lines.value = [..._lines.value, line];
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SpikeApp());
  unawaited(runSpike());
}

class SpikeApp extends StatelessWidget {
  const SpikeApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('S3 + S7 spike')),
          body: ValueListenableBuilder<List<String>>(
            valueListenable: _lines,
            builder: (_, l, __) => ListView(
              padding: const EdgeInsets.all(8),
              children: [for (final s in l) Text(s, style: const TextStyle(fontSize: 11))],
            ),
          ),
        ),
      );
}

/// Plays clip bytes and waits for the completion event.
class Clips {
  final AudioPlayer player = AudioPlayer();
  Future<void> play(AudioClip clip) async {
    final f = File('${Directory.systemTemp.path}/clip_${clip.mediaAssetId.hashCode}.mp3')
      ..writeAsBytesSync(clip.bytes, flush: true);
    final done = player.onPlayerComplete.first.timeout(const Duration(seconds: 20));
    final sw = Stopwatch()..start();
    await player.play(DeviceFileSource(f.path, mimeType: clip.mimeType));
    try {
      await done;
      final d = await player.getDuration();
      log('clip complete: wall ${sw.elapsedMilliseconds} ms, duration $d, bytes ${clip.bytes.length}, region ${clip.region}, listed ${clip.durationMs} ms');
    } on TimeoutException {
      log('clip: NO completion event within 20 s');
    }
  }
}

class DeviceTts implements NativeOsTtsProvider {
  final FlutterTts tts = FlutterTts();
  @override
  String get name => 'flutter_tts';
  @override
  bool get isCloud => false;
  @override
  bool get isEnabled => true;
  @override
  Future<bool> canSpeak(String text, LanguageCode language) async => true;
  @override
  Future<Result<void, LkpError>> speak(String text, LanguageCode language,
      {String? voiceId, double? rate}) async {
    await tts.awaitSpeakCompletion(true);
    final tag = const {'en': 'en-US', 'vi': 'vi-VN', 'de': 'de-DE', 'zh': 'zh-CN'}[language.language] ?? language.tag;
    final set = await tts.setLanguage(tag);
    final sw = Stopwatch()..start();
    final r = await tts.speak(text);
    log('tts "$text" [$tag] setLanguage=$set speak=$r after ${sw.elapsedMilliseconds} ms');
    return const Success(null);
  }

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async => const [];
}

Future<Map<String, String?>> locations(List<String> names) async {
  final r = await _pad.invokeMapMethod<String, String?>('locations', names);
  return r ?? {};
}

Future<Directory> merge(Map<String, String?> locs, Directory root) async {
  final merged = Directory('${root.path}/packs')..createSync(recursive: true);
  for (final e in merged.listSync()) {
    if (FileSystemEntity.isLinkSync(e.path)) Link(e.path).deleteSync();
  }
  for (final p in locs.values.whereType<String>()) {
    for (final f in Directory(p).listSync().whereType<File>()) {
      Link('${merged.path}/${f.uri.pathSegments.last}').createSync(f.path);
    }
  }
  return merged;
}

Future<LexiconSdk?> open(Directory merged, Directory root, DeviceTts tts, Clips clips) async {
  final sw = Stopwatch()..start();
  final r = await (LexiconSdkBuilder()
        ..withTtsProviders(native: tts)
        ..withAudioPlayer(clips.play))
      .openBundledPacks(
    directory: merged,
    appVersion: '0.0.1',
    verificationState: File('${root.path}/pack_check.json'),
    userDatabase: File('${root.path}/user.sqlite'),
  );
  log('openBundledPacks: ${sw.elapsedMilliseconds} ms ok=${r.isSuccess} ${r.errorOrNull?.message ?? ''}');
  final sdk = r.valueOrNull;
  if (sdk != null) {
    log('packs=${sdk.packs.map((p) => p.packId).toList()} problems=${sdk.packProblems.map((p) => '${p.packId}:${p.issue.name}').toList()}');
  }
  return sdk;
}

Future<Map<String, String?>> ensure(String name, List<String> all) async {
  var locs = await locations(all);
  if (locs[name] != null) return locs;
  log('$name not installed, fetching');
  final sw = Stopwatch()..start();
  await _pad.invokeMethod('fetch', [name]);
  for (var i = 0; i < 90; i++) {
    final s = await _pad.invokeMapMethod<String, dynamic>('states', [name]);
    final st = (s?[name] as Map?)?['status'];
    log('$name state: ${s?[name]}');
    if (st == 4 || st == 5 || st == 6) break;
    await Future<void>.delayed(const Duration(seconds: 2));
  }
  locs = await locations(all);
  log('$name fetched in ${sw.elapsedMilliseconds} ms, location ${locs[name]}');
  return locs;
}

Future<void> runSpike() async {
  try {
    final root = await getApplicationSupportDirectory();
    final tts = DeviceTts();
    final clips = Clips();
    final vi = LanguageCode('vi');
    log('support dir: ${root.path}');

    // ---- S3 step 1: where are the asset packs?
    const all = ['vi_pack', 'vi_audio_pack'];
    var locs = await ensure('vi_pack', all);
    log('locations: $locs');
    final states = await _pad.invokeMapMethod<String, dynamic>('states', ['vi_pack', 'vi_audio_pack']);
    log('states: $states');

    // ---- S3 step 2: open what is there (audio pack not fetched yet)
    var merged = await merge(locs, root);
    log('merged files: ${merged.listSync().map((e) => e.uri.pathSegments.where((s) => s.isNotEmpty).last).toList()}');
    var sdk = await open(merged, root, tts, clips);
    if (sdk == null) return;
    var r = await sdk.search('nhà', sourceLanguage: vi, limit: 5);
    log('search nhà: ${r.valueOrNull?.map((x) => x.headword).take(4).toList()} ${r.errorOrNull?.message ?? ''}');
    final ac = await sdk.knowledge.findLexemesByLemma('nhà', languageCode: vi);
    log('lexemes nhà: ${ac.valueOrNull?.length}');

    // ---- S3 step 3: second start (verification state cached)
    await sdk.close();
    sdk = await open(merged, root, tts, clips);
    if (sdk == null) return;

    // ---- S3 step 4: fetch the on-demand audio pack
    if (locs['vi_audio_pack'] == null) {
      locs = await ensure('vi_audio_pack', all);
      await sdk.close();
      merged = await merge(locs, root);
      sdk = await open(merged, root, tts, clips);
      if (sdk == null) return;
    }

    // ---- S7: recorded audio through the SDK, then device voices
    for (final l in (ac.valueOrNull ?? [])) {
      final c = await sdk.knowledge.getAudioClips(l.id);
      log('audio clips for nhà (${l.partOfSpeech}): ${c.valueOrNull?.length}');
    }
    final sp = await sdk.speak('nhà', vi);
    log('sdk.speak nhà -> source=${sp.valueOrNull?.source} provider=${sp.valueOrNull?.providerName} err=${sp.errorOrNull?.message}');
    for (final t in const [('hello', 'en'), ('xin chào', 'vi'), ('Haus', 'de'), ('你好', 'zh')]) {
      final ok = await tts.tts.isLanguageAvailable(const {'en': 'en-US', 'vi': 'vi-VN', 'de': 'de-DE', 'zh': 'zh-CN'}[t.$2]!);
      log('tts language ${t.$2} available=$ok');
      final res = await tts.speak(t.$1, LanguageCode(t.$2));
      log('tts ${t.$2} -> ${res.isSuccess}');
    }
    log('SPIKE DONE');
  } catch (e, st) {
    log('EXCEPTION $e\n$st');
  }
}
