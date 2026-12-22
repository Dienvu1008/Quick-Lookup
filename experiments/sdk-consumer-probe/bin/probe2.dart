import 'dart:convert';
import 'dart:io';
import 'package:lexicon_sdk/lexicon_sdk.dart';

T ok<T>(Result<T, LkpError> r, String what) {
  if (r case Success(:final value)) return value;
  print('FAIL $what: ${r.errorOrNull?.message}');
  exit(2);
}

int pct(List<int> v, double p) {
  final s = [...v]..sort();
  return s[((s.length - 1) * p).round()];
}

Future<void> main(List<String> args) async {
  stdout.encoding = utf8;
  final work = Directory(args[1]);
  final sw = Stopwatch()..start();
  final sdk = ok(
      await LexiconSdkBuilder().openBundledPacks(
        directory: Directory(args[0]),
        appVersion: '0.0.1',
        verificationState: File('${work.path}/bundle_state.json'),
        userDatabase: File('${work.path}/user.sqlite'),
      ),
      'open');
  print('second open (state cached): ${sw.elapsedMilliseconds} ms');
  final en = LanguageCode('en'), vi = LanguageCode('vi'), de = LanguageCode('de'), zh = LanguageCode('zh');
  print('persisted saved items after reopen: ${ok(await sdk.learning.listSavedItems(), 'l').length}, history: ${ok(await sdk.learning.getLookupHistory(), 'h').length}');

  final queries = <(String, LanguageCode?)>[
    ('run', en), ('house', en), ('give', en), ('Haus', de), ('Zeit', de), ('学习', zh), ('你好', zh), ('nhà', vi), ('xin', vi), ('house', null), ('time', null), ('a', null)
  ];
  // Warm-up then 5 rounds.
  for (final q in queries) {
    await sdk.search(q.$1, sourceLanguage: q.$2, limit: 20);
  }
  final times = <String, List<int>>{};
  for (var round = 0; round < 5; round++) {
    for (final q in queries) {
      final w = Stopwatch()..start();
      ok(await sdk.search(q.$1, sourceLanguage: q.$2, limit: 20), 'search');
      (times['${q.$1}/${q.$2?.tag ?? 'any'}'] ??= []).add(w.elapsedMilliseconds);
    }
  }
  print('warm search ms (median/max): ${times.entries.map((e) => '${e.key}=${pct(e.value, .5)}/${pct(e.value, 1)}').join('  ')}');
  final all = times.values.expand((x) => x).toList();
  print('warm search overall p50=${pct(all, .5)} p95=${pct(all, .95)} max=${pct(all, 1)}');

  final acT = <int>[];
  for (final pfx in ['h', 'ho', 'hou', 'hous', 'comp', 'ge', 'ver']) {
    final w = Stopwatch()..start();
    ok(await sdk.autocomplete(pfx, sourceLanguage: null, limit: 10), 'ac');
    acT.add(w.elapsedMilliseconds);
  }
  print('autocomplete ms per prefix (any language): $acT');

  // Translation investigation.
  for (final h in [('house', en), ('nhà', vi), ('Haus', de), ('学习', zh), ('run', en)]) {
    final lex = ok(await sdk.knowledge.findLexemesByLemma(h.$1, languageCode: h.$2), 'find');
    for (final l in lex.take(2)) {
      final direct = ok(await sdk.knowledge.getTranslationsOfLexeme(l.id), 'trLex');
      final senses = ok(await sdk.knowledge.getSenses(l.id), 'senses');
      var bySense = 0;
      for (final s in senses) {
        bySense += ok(await sdk.knowledge.getTranslationsOfSense(s.id), 'trSense').length;
      }
      final byLang = ok(await sdk.knowledge.getTranslationsByLanguage(l.id, languages: [vi, en, de, zh], includeIndirect: true), 'trByLang');
      print('translations ${h.$1}(${l.languageCode.tag}) pos=${l.partOfSpeech}: direct(lexeme)=${direct.length} direct(sense sum)=$bySense byLanguage=${byLang.length} sample=${byLang.take(4).map((e) => '${e.translation.targetLanguageCode.tag}:${e.translation.targetText}${e.isIndirect ? '*' : ''}').toList()}');
    }
  }
  await sdk.close();
}
