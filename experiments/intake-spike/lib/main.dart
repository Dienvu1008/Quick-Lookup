// Spike S6: Android intake (share, PROCESS_TEXT, deep link, tile + clipboard).
// Every request is logged with the time from the intent to the painted entry.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:path_provider/path_provider.dart';

const _ch = MethodChannel('ql/intake');
final view = ValueNotifier<String>('waiting for a lookup');
LexiconSdk? sdk;
final _ready = Completer<void>();

void log(String s) {
  debugPrint('SPIKE: $s');
  _ch.invokeMethod('log', s);
}

LanguageCode guess(String t) {
  if (RegExp(r'[\u4e00-\u9fff]').hasMatch(t)) return LanguageCode('zh');
  if (RegExp(r'[ăâđêôơưàáạảãèéẹẻẽìíịỉĩòóọỏõùúụủũỳýỵỷỹ]').hasMatch(t.toLowerCase())) return LanguageCode('vi');
  if (RegExp(r'[äöüßÄÖÜ]').hasMatch(t)) return LanguageCode('de');
  return LanguageCode('en');
}

Future<void> handle(Map<dynamic, dynamic> m) async {
  final origin = m['origin'];
  final raw = (m['text'] as String?) ?? '';
  final t0 = (m['t0'] as int?) ?? 0;
  await _ready.future;
  final s = sdk;
  final sw = Stopwatch()..start();
  // Normalize: trim, collapse whitespace, cap the length the lookup sees.
  final text = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
  final capped = text.length > 200 ? text.substring(0, 200) : text;
  String result;
  if (s == null) {
    result = 'dictionary not available';
  } else if (capped.isEmpty) {
    result = 'nothing to look up';
  } else {
    final lang = m['lang'] is String ? LanguageCode(m['lang'] as String) : guess(capped);
    final toks = (await s.tokenize(capped, lang)).valueOrNull ?? const <Token>[];
    if (toks.isEmpty) {
      result = 'no tokens';
    } else {
      final t = toks.first;
      final ctx = LookupContext(token: t, surroundingText: capped, sourceLanguage: lang, kind: LookupContextKind.example);
      final r = (await s.lookupToken(t, capped, lang, ctx)).valueOrNull;
      final c = (r == null || r.candidates.isEmpty) ? null : r.candidates.first;
      result = c == null
          ? 'no entry for "${t.text}"'
          : '${c.lexeme.lemma} (${lang.tag}, ${c.matchKind.name}, tokens ${toks.length}): ${c.senses.isEmpty ? '' : c.senses.first.definitionText}';
    }
  }
  final lookupMs = sw.elapsedMilliseconds;
  view.value = '[$origin] $result';
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    final now = await _ch.invokeMethod<int>('now') ?? 0;
    log('intake origin=$origin len=${raw.length} readOnly=${m['readOnly']} caller=${m['caller']} hasClip=${m['hasClip']} '
        'lookup=${lookupMs}ms intentToPaint=${t0 == 0 ? '?' : now - t0}ms result="${result.length > 80 ? result.substring(0, 80) : result}"');
  });
}

Future<void> openSdk() async {
  final dir = await _ch.invokeMethod<String>('packDir');
  final support = await getApplicationSupportDirectory();
  final sw = Stopwatch()..start();
  final r = await LexiconSdkBuilder().openBundledPacks(
    directory: Directory(dir!),
    appVersion: '0.0.1',
    verificationState: File('${support.path}/pack_check.json'),
    userDatabase: File('${support.path}/user.sqlite'),
  );
  sdk = r.valueOrNull;
  log('sdk open ${sw.elapsedMilliseconds} ms ok=${r.isSuccess} ${r.errorOrNull?.message ?? ''} packs=${sdk?.packs.map((p) => p.packId).toList()} problems=${sdk?.packProblems.length}');
  _ready.complete();
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _ch.setMethodCallHandler((call) async {
    if (call.method == 'intake') unawaited(handle(call.arguments as Map));
  });
  runApp(MaterialApp(
    home: Scaffold(
      appBar: AppBar(title: const Text('S6 intake spike')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ValueListenableBuilder<String>(
          valueListenable: view,
          builder: (_, v, __) => Text(v, style: const TextStyle(fontSize: 18)),
        ),
      ),
    ),
  ));
  unawaited(openSdk());
  unawaited(() async {
    final m = await _ch.invokeMethod<Map>('initial');
    log('initial request: ${m?['origin']}');
    if (m != null) await handle(m);
  }());
}
