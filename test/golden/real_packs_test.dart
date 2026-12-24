// Real-pack acceptance checks A-02 (search) and A-03 (lookup), plus entry
// timing. Runs only when QL_REAL_PACK_DIR points to a dataset release
// directory (catalog.json + packs); normal CI skips it (testing strategy 2).
//
//   $env:QL_REAL_PACK_DIR = 'C:\...\packs-2026.12.18'; flutter test test/golden
@Tags(['real-packs'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/sdk/lookup_gateway.dart';
import 'package:quicklookup/core/sdk/outcome.dart';

/// The value of a Ready outcome; fails the test otherwise.
T ready<T>(Outcome<T> o) => switch (o) {
  Ready<T>(:final value) => value,
  _ => throw TestFailure('expected Ready, got $o'),
};

void main() {
  final packDir = Platform.environment['QL_REAL_PACK_DIR'];
  final skip = packDir == null || !File('$packDir/catalog.json').existsSync()
      ? 'QL_REAL_PACK_DIR not set'
      : null;
  late LookupGateway gw;
  late Directory data;

  setUpAll(() async {
    if (skip != null) return;
    data = Directory.systemTemp.createTempSync('ql_golden_');
    final outcome = await LookupGateway.open(
      packDirectory: Directory(packDir!),
      dataDirectory: data,
      appVersion: 'golden',
    );
    gw = (outcome as Ready<LookupGateway>).value;
  });
  tearDownAll(() async {
    if (skip != null) return;
    await gw.close();
    try {
      data.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows may still hold the user database for a moment.
    }
  });

  Map<String, Object?> golden(String name) =>
      jsonDecode(File('test/golden/$name').readAsStringSync())
          as Map<String, Object?>;

  test('A-02: search golden list', () async {
    final misses = <String>[];
    final times = <int>[];
    for (final q
        in (golden('search_golden.json')['queries']! as List)
            .cast<Map<String, Object?>>()) {
      final w = Stopwatch()..start();
      final r = await gw.search(
        q['q']! as String,
        sourceLanguage: q['lang']! as String,
        limit: 10,
      );
      times.add(w.elapsedMilliseconds);
      final heads = ready(r).map((h) => h.headword).take(3).toList();
      if (!heads.contains(q['expect'])) {
        misses.add(
          '${q['lang']} "${q['q']}" -> $heads (expected ${q['expect']})',
        );
      }
    }
    times.sort();
    // ignore: avoid_print
    print(
      'A-02 search: ${40 - misses.length}/40, p50 ${times[times.length ~/ 2]} ms, '
      'max ${times.last} ms\n${misses.join('\n')}',
    );
    expect(misses, isEmpty);
  }, skip: skip);

  test('A-03: lookup golden list', () async {
    final misses = <String>[];
    final gaps = <String>[];
    for (final s
        in (golden('lookup_golden.json')['sentences']! as List)
            .cast<Map<String, Object?>>()) {
      final text = s['text']! as String;
      final lang = s['lang']! as String;
      final tokens = ready(await gw.tokenize(text, lang));
      final token = tokens.where((t) => t.text == s['token']).firstOrNull;
      if (token == null) {
        misses.add(
          '$lang "$text": no token "${s['token']}" in '
          '${tokens.map((t) => t.text).toList()}',
        );
        continue;
      }
      final r = ready(await gw.lookupToken(text, token, lang));
      final top = r.candidates.take(3).toList();
      final hit = top.where((c) => c.lemma == s['expect']).firstOrNull;
      if (hit == null && s['knownGap'] != null) {
        gaps.add('$lang "${s['token']}": known gap: ${s['knownGap']}');
      } else if (hit == null) {
        misses.add(
          '$lang "${s['token']}" -> ${top.map((c) => '${c.lemma}/${c.matchKind}').toList()} '
          '(expected ${s['expect']})',
        );
      } else if (s['kind'] != null && hit.matchKind != s['kind']) {
        misses.add(
          '$lang "${s['token']}" -> ${hit.lemma} is ${hit.matchKind}, expected ${s['kind']}',
        );
      }
    }
    // ignore: avoid_print
    print(
      'A-03 lookup: ${20 - misses.length - gaps.length}/20 met, ${gaps.length} known gap(s)\n${[...misses, ...gaps].join('\n')}',
    );
    expect(misses, isEmpty);
  }, skip: skip);

  test('entry views build within budget', () async {
    final times = <String>[];
    for (final q in const [
      ('bank', 'en'),
      ('house', 'en'),
      ('Haus', 'de'),
      ('学习', 'zh'),
      ('nhà', 'vi'),
    ]) {
      final w = Stopwatch()..start();
      final h = ready(await gw.headword(q.$1, q.$2));
      final ms = w.elapsedMilliseconds;
      final v = h.entries.first;
      times.add(
        '${q.$1}: $ms ms, ${h.entries.length} entries '
        '(${h.entries.map((e) => '${e.partOfSpeech}/${e.senses.length}').join(', ')}); '
        'main: ${v.senses.length} senses, '
        '${v.senses.fold<int>(0, (n, s) => n + s.translations.length)} sense translations, '
        '${v.generalTranslations.length} general, ${v.forms.length} forms, '
        '${v.pronunciations.length} IPA, ${v.recordingCount} recordings, '
        '${v.illustrations.length} pictures, source ${v.sourceName}',
      );
      expect(v.senses, isNotEmpty);
      expect(v.partOfSpeech, isNot('name'), reason: 'main entry first');
      expect(ms, lessThan(2000), reason: q.$1);
    }
    // ignore: avoid_print
    print(times.join('\n'));
  }, skip: skip);

  test('lookupText tries every language (risk R-26)', () async {
    final out = <String>[];
    for (final t in const [
      'Haus',
      'anmeckert',
      'house',
      'nhà',
      'chiến',
      '学习',
      'give up',
    ]) {
      final r = await gw.lookupText(t);
      out.add(switch (r) {
        Ready(:final value) =>
          '$t -> ${value.language} ${value.candidates.first.lemma} '
              '(${value.candidates.first.matchKind})',
        Unavailable(:final reason) => '$t -> unavailable $reason',
        Failed(:final message) => '$t -> failed $message',
      });
    }
    // ignore: avoid_print
    print(out.join('\n'));
    expect(out.where((l) => l.startsWith('Haus ->')).single, contains('de '));
  }, skip: skip);
}
