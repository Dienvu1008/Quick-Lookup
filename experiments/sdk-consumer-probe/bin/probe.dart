import 'dart:convert';
import 'dart:io';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/licenses.dart';

T ok<T>(Result<T, LkpError> r, String what) {
  if (r case Success(:final value)) return value;
  print('FAIL $what: ${r.errorOrNull?.message}');
  exit(2);
}

Future<void> main(List<String> args) async {
  stdout.encoding = utf8;
  final packDir = Directory(args[0]);
  final work = Directory(args[1])..createSync(recursive: true);
  final sw = Stopwatch()..start();
  final opened = await (LexiconSdkBuilder()).openBundledPacks(
    directory: packDir,
    appVersion: '0.0.1',
    verificationState: File('${work.path}/bundle_state.json'),
    userDatabase: File('${work.path}/user.sqlite'),
  );
  print('open: ${sw.elapsedMilliseconds} ms success=${opened.isSuccess}');
  final sdk = ok(opened, 'open');
  print('packs: ${sdk.packs.length} langs: ${sdk.installedLanguages.map((l) => l.tag).toList()}');
  print('problems: ${sdk.packProblems.map((p) => '${p.packId}:${p.issue.name}').toList()}');

  final en = LanguageCode('en'), vi = LanguageCode('vi'), de = LanguageCode('de'), zh = LanguageCode('zh');
  for (final q in [('run', en), ('hello', en), ('xin chào', vi), ('Haus', de), ('你好', zh), ('give up', en), ('nhà', vi), ('house', null)]) {
    final w = Stopwatch()..start();
    final r = ok(await sdk.search(q.$1, sourceLanguage: q.$2, limit: 5), 'search ${q.$1}');
    final ms = w.elapsedMilliseconds;
    print('search "${q.$1}" ($ms ms): ${r.map((x) => '${x.headword}[${x.languageCode.tag}/${x.matchKind.name}]').take(4).toList()}');
  }
  final ac = ok(await sdk.autocomplete('comp', sourceLanguage: en, limit: 5), 'autocomplete');
  print('autocomplete comp: $ac');
  final ac2 = ok(await sdk.autocomplete('学', sourceLanguage: zh, limit: 5), 'autocomplete zh');
  print('autocomplete 学: $ac2');

  final sentences = [
    ('He decided to give up smoking last year.', 'give', en),
    ('Ich rufe dich morgen an.', 'rufe', de),
    ('Der Wohnungsschlüssel liegt auf dem Tisch.', 'Wohnungsschlüssel', de),
    ('我今天去学校学习汉语。', '学习', zh),
    ('Tôi đang học tiếng Anh.', 'học', vi),
    ('The bank of the river was muddy.', 'bank', en),
    ('She ran out of patience.', 'ran', en),
  ];
  for (final s in sentences) {
    final toks = ok(await sdk.tokenize(s.$1, s.$3), 'tokenize');
    final t = toks.where((t) => t.text == s.$2).firstOrNull ?? toks.first;
    final ctx = LookupContext(token: t, surroundingText: s.$1, sourceLanguage: s.$3, kind: LookupContextKind.example);
    final w = Stopwatch()..start();
    final lr = ok(await sdk.lookupToken(t, s.$1, s.$3, ctx), 'lookup');
    print('lookup "${t.text}" tokens=${toks.map((x) => x.text).toList()} (${w.elapsedMilliseconds} ms) ambiguous=${lr.isAmbiguous}: '
        '${lr.candidates.take(3).map((c) => '${c.lexeme.lemma}/${c.matchKind.name}/senses=${c.senses.length}/rel=${c.relevance}').toList()}');
  }

  final tk = Token(text: 'run', start: 0, end: 3, language: en);
  final lr = ok(await sdk.lookupToken(tk, 'run', en, LookupContext(token: tk, surroundingText: 'run', sourceLanguage: en, kind: LookupContextKind.example)), 'lookup run');
  final cand = lr.candidates.first;
  final sense = cand.senses.first;
  final saved = ok(await sdk.learning.saveWordSense(sense.id), 'save');
  final col = ok(await sdk.learning.createCollection('Probe'), 'collection');
  ok(await sdk.learning.addToCollection(saved.id, col.id), 'addToCollection');
  ok(await sdk.learning.addTag(saved.id, 'probe'), 'tag');
  ok(await sdk.learning.setNote(saved.id, 'note'), 'note');
  print('saved items: ${ok(await sdk.learning.listSavedItems(), 'list').length}, collection items: ${ok(await sdk.learning.getCollectionItems(col.id), 'items').length}');
  ok(await sdk.learning.recordLookup(wordSenseId: sense.id, queryText: 'run', context: HistoryLookupContext(token: 'run', surroundingText: 'run', sourceLanguage: en, kind: 'example')), 'history');
  print('history: ${ok(await sdk.learning.getLookupHistory(), 'getHistory').length}');
  final backup = ok(await sdk.learning.exportBackup(), 'backup');
  print('backup bytes: ${backup.length}');

  // Knowledge detail for a few headwords across languages.
  for (final h in [('house', en), ('Haus', de), ('学习', zh), ('nhà', vi)]) {
    final lex = ok(await sdk.knowledge.findLexemesByLemma(h.$1, languageCode: h.$2), 'find ${h.$1}');
    if (lex.isEmpty) {
      print('detail ${h.$1}: no lexeme');
      continue;
    }
    final lid = lex.first.id;
    final senses = ok(await sdk.knowledge.getSenses(lid), 'senses');
    final tr = ok(await sdk.knowledge.getTranslationsByLanguage(lid, senseId: senses.isEmpty ? null : senses.first.id, languages: [vi, en], includeIndirect: true), 'tr');
    print('detail ${h.$1}: lexemes=${lex.length} senses=${senses.length} '
        'forms=${ok(await sdk.knowledge.getForms(lid), 'forms').length} '
        'pron=${ok(await sdk.knowledge.getPronunciations(lid), 'pron').length} '
        'examples=${ok(await sdk.knowledge.getExamplesOfLexeme(lid), 'ex').length} '
        'audio=${ok(await sdk.knowledge.getAudioClips(lid), 'audio').length} '
        'illus=${ok(await sdk.knowledge.getIllustrations(lid), 'illus').length} '
        'relations=${ok(await sdk.knowledge.getRelations(lid), 'rel').length} '
        'translations(vi,en)=${tr.length} e.g. ${tr.take(3).map((e) => e.translation.targetText).toList()}');
  }

  final ds = ok(await sdk.dataSources(), 'dataSources');
  print('dataSources: ${ds.length}; licenses: ${ds.map((d) => d.licenseId).toSet()}');
  print('required license texts: ${requiredLicenseTexts(ds).length}');
  print('tts capability (no provider registered): ${sdk.capabilities[SdkCapability.tts]}');
  await sdk.close();
  print('PROBE DONE');
}
