// Spike S1: popup UI. The native runner owns the window, the hotkey and the
// selection capture; this file opens the real packs and renders one entry.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

const _ch = MethodChannel('ql/popup');

class Entry {
  Entry(this.text, this.state, {this.head = '', this.pos = '', this.def = '', this.trans = const [], this.ms = 0});
  final String text;
  final String state; // loading | ready | none | error
  final String head, pos, def;
  final List<String> trans;
  final int ms;
}

final entry = ValueNotifier<Entry?>(null);
LexiconSdk? sdk;
int _seq = 0;

void nlog(String s) => _ch.invokeMethod('log', s);

LanguageCode guess(String t) {
  if (RegExp(r'[\u4e00-\u9fff]').hasMatch(t)) return LanguageCode('zh');
  if (RegExp(r'[ăâđêôơưàáạảãèéẹẻẽìíịỉĩòóọỏõùúụủũỳýỵỷỹ]').hasMatch(t.toLowerCase())) return LanguageCode('vi');
  if (RegExp(r'[äöüßÄÖÜ]').hasMatch(t)) return LanguageCode('de');
  return LanguageCode('en');
}

Future<Entry> lookup(String text) async {
  final s = sdk;
  final sw = Stopwatch()..start();
  if (s == null) return Entry(text, 'error', def: 'Dictionary is still loading');
  final clean = text.trim().split(RegExp(r'\s+')).take(3).join(' ');
  if (clean.isEmpty) return Entry(text, 'none', def: 'No text selected');
  var lang = guess(clean);
  for (final l in [lang, if (lang.tag == 'en') LanguageCode('de')]) {
    final toks = (await s.tokenize(clean, l)).valueOrNull ?? const <Token>[];
    if (toks.isEmpty) continue;
    final t = toks.first;
    final ctx = LookupContext(token: t, surroundingText: clean, sourceLanguage: l, kind: LookupContextKind.example);
    final r = (await s.lookupToken(t, clean, l, ctx)).valueOrNull;
    if (r == null || r.candidates.isEmpty) continue;
    final c = r.candidates.first;
    final sense = c.senses.isEmpty ? null : c.senses.first;
    final tr = sense == null
        ? <TranslationEntry>[]
        : ((await s.knowledge.getTranslationsByLanguage(c.lexeme.id,
                    senseId: sense.id, languages: [LanguageCode('vi'), LanguageCode('en')], includeIndirect: true))
                .valueOrNull ??
            const <TranslationEntry>[]);
    return Entry(text, 'ready',
        head: c.lexeme.lemma,
        pos: '${c.lexeme.partOfSpeech} · ${l.tag} · ${c.matchKind.name}',
        def: sense?.definitionText ?? '',
        trans: [for (final e in tr.take(4)) e.translation.targetText],
        ms: sw.elapsedMilliseconds);
  }
  return Entry(text, 'none', def: 'No entry found', ms: sw.elapsedMilliseconds);
}

Future<void> openSdk() async {
  // Packaged: packs/ next to the executable (read-only install folder).
  final beside = '${File(Platform.resolvedExecutable).parent.path}\\packs';
  final dir = Platform.environment['QL_PACK_DIR'] ??
      (Directory(beside).existsSync() ? beside : r'C:\Users\Dienv\lkp-data\packs-2026.12.18');
  final tmp = Directory.systemTemp.path;
  nlog('exe ${Platform.resolvedExecutable}; pack dir $dir; temp $tmp');
  final sw = Stopwatch()..start();
  final r = await LexiconSdkBuilder().openBundledPacks(
    directory: Directory(dir),
    appVersion: '0.0.1',
    verificationState: File('$tmp/ql_popup_state.json'),
    userDatabase: File('$tmp/ql_popup_user.sqlite'),
  );
  sdk = r.valueOrNull;
  nlog('sdk open ${sw.elapsedMilliseconds} ms ok=${r.isSuccess} packs=${sdk?.packs.length} problems=${sdk?.packProblems.length}');
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _ch.setMethodCallHandler((call) async {
    if (call.method == 'lookup') {
      final a = Map<String, dynamic>.from(call.arguments as Map);
      final seq = a['seq'] as int;
      _seq = seq;
      final text = a['text'] as String;
      entry.value = Entry(text, 'loading');
      WidgetsBinding.instance.addPostFrameCallback((_) => _ch.invokeMethod('painted', {'seq': seq, 'stage': 'shell'}));
      final e = await lookup(text);
      if (seq != _seq) return;
      entry.value = e;
      WidgetsBinding.instance.addPostFrameCallback((_) => _ch.invokeMethod('painted', {'seq': seq, 'stage': 'content'}));
      nlog('lookup seq $seq "${text.length > 30 ? text.substring(0, 30) : text}" -> ${e.state} in ${e.ms} ms');
    } else if (call.method == 'hidden') {
      _seq++;
      entry.value = null;
    }
  });
  runApp(const PopupApp());
  unawaited(openSdk());
}

class PopupApp extends StatelessWidget {
  const PopupApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        home: Focus(
          autofocus: true,
          onKeyEvent: (node, ev) {
            if (ev is KeyDownEvent && ev.logicalKey == LogicalKeyboardKey.escape) {
              _ch.invokeMethod('dismiss');
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: Scaffold(
            body: ValueListenableBuilder<Entry?>(
              valueListenable: entry,
              builder: (_, e, __) => Padding(
                padding: const EdgeInsets.all(14),
                child: e == null
                    ? const SizedBox.shrink()
                    : e.state == 'loading'
                        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(e.text, style: const TextStyle(fontSize: 18)),
                            const SizedBox(height: 8),
                            const LinearProgressIndicator(),
                          ])
                        : e.state == 'ready'
                            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(e.head, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
                                Text(e.pos, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                                const SizedBox(height: 8),
                                Text(e.def, maxLines: 4, overflow: TextOverflow.ellipsis),
                                const Spacer(),
                                Wrap(spacing: 6, children: [for (final t in e.trans) Chip(label: Text(t))]),
                              ])
                            : Text(e.def),
              ),
            ),
          ),
        ),
      );
}
