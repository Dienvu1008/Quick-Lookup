import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/sdk/lookup_gateway.dart';
import 'package:lexicon_sdk/testing.dart' show Sample;
import 'package:quicklookup/core/sdk/outcome.dart';
import 'package:quicklookup/core/sdk/views.dart';

import '../support/sample_packs.dart';

void main() {
  late SampleBundle bundle;

  setUp(() async => bundle = await SampleBundle.create());
  tearDown(() => bundle.dispose());

  test('opens the sample bundle through the real SDK', () async {
    final outcome = await LookupGateway.open(
      packDirectory: bundle.packs,
      dataDirectory: bundle.data,
      appVersion: 'test',
    );
    expect(outcome, isA<Ready<LookupGateway>>());
    final gw = (outcome as Ready<LookupGateway>).value;
    addTearDown(gw.close);
    expect(gw.status.packs, isNotEmpty);
    expect(gw.status.problems, isEmpty);
    expect(gw.status.languages, containsAll(['en', 'vi']));
    expect(File('${bundle.data.path}/user.sqlite').existsSync(), isTrue);
  });

  test('a directory without catalog.json is reported as unavailable', () async {
    final empty = Directory('${bundle.root.path}/empty')..createSync();
    final outcome = await LookupGateway.open(
      packDirectory: empty,
      dataDirectory: bundle.data,
      appVersion: 'test',
    );
    expect(outcome, isA<Unavailable<LookupGateway>>());
    expect((outcome as Unavailable).reason, 'no-catalog');
  });

  test('a missing pack is reported, the rest still opens', () async {
    final catalog =
        jsonDecode(File('${bundle.packs.path}/catalog.json').readAsStringSync())
            as Map;
    final packs = (catalog['packs'] as List).cast<Map<String, Object?>>();
    final dependent = packs.firstWhere(
      (p) => (p['dependsOn'] as List).isNotEmpty,
      orElse: () => packs.last,
    );
    File('${bundle.packs.path}/${dependent['file']}').deleteSync();

    final outcome = await LookupGateway.open(
      packDirectory: bundle.packs,
      dataDirectory: bundle.data,
      appVersion: 'test',
    );
    final gw = (outcome as Ready<LookupGateway>).value;
    addTearDown(gw.close);
    expect(
      gw.status.problems.map((p) => p.packId),
      contains(dependent['packId']),
    );
    expect(
      gw.status.packs.map((p) => p.packId),
      isNot(contains(dependent['packId'])),
    );
  });

  group('search, entry and lookup', () {
    late LookupGateway gw;
    setUp(() async {
      gw =
          (await LookupGateway.open(
                    packDirectory: bundle.packs,
                    dataDirectory: bundle.data,
                    appVersion: 'test',
                  )
                  as Ready<LookupGateway>)
              .value;
    });
    tearDown(() => gw.close());

    test('search finds a headword, scoped and unscoped', () async {
      final all = (await gw.search('house') as Ready<List<SearchHit>>).value;
      expect(all.first.headword, 'house');
      expect(all.first.language, 'en');
      final vi =
          (await gw.search('nhà', sourceLanguage: 'vi')
                  as Ready<List<SearchHit>>)
              .value;
      expect(vi.map((h) => h.language).toSet(), {'vi'});
      expect(await gw.search('   '), isA<Ready<List<SearchHit>>>());
      expect(
        await gw.search('x', sourceLanguage: '!!'),
        isA<Unavailable<Object?>>(),
      );
    });

    test('entry has definitions, translations and corpus examples', () async {
      final e = (await gw.entry(Sample.houseLexeme) as Ready<EntryView>).value;
      expect(e.headword, 'house');
      expect(e.senses.single.definition, 'a building to live in');
      expect(e.senses.single.translations.map((t) => t.text), ['nhà']);
      expect(e.generalTranslations.map((t) => t.text), ['nhà']);
      expect(e.examples.single.text, 'I look at the house.');
      expect(e.examples.single.translations.single.text, 'Tôi nhìn ngôi nhà.');
      expect(await gw.entry('no_such_id'), isA<Unavailable<Object?>>());
    });

    test('headword lists the entries of one spelling', () async {
      final h = (await gw.headword('house', 'en') as Ready<HeadwordView>).value;
      expect(h.entries.single.lexemeId, Sample.houseLexeme);
      expect(await gw.headword('nothing', 'en'), isA<Unavailable<Object?>>());
    });

    test('tap-to-lookup finds the word of a token in its sentence', () async {
      const s = 'I look at the house.';
      final tokens =
          (await gw.tokenize(s, 'en') as Ready<List<TokenView>>).value;
      final look = tokens.firstWhere((t) => t.text == 'look');
      final r =
          (await gw.lookupToken(s, look, 'en') as Ready<LookupView>).value;
      expect(r.candidates.first.lemma, 'look');
      expect(r.candidates.first.firstDefinition, 'to use the eyes');
    });

    test('lookupText picks the language that has the word', () async {
      final r = (await gw.lookupText('nhà') as Ready<LookupView>).value;
      expect(r.language, 'vi');
      expect(await gw.lookupText('qqqq'), isA<Unavailable<Object?>>());
      expect(await gw.lookupText('  '), isA<Unavailable<Object?>>());
    });
  });

  test('a damaged catalog is a failure, not a crash', () async {
    File('${bundle.packs.path}/catalog.json').writeAsStringSync('{not json');
    final outcome = await LookupGateway.open(
      packDirectory: bundle.packs,
      dataDirectory: bundle.data,
      appVersion: 'test',
    );
    expect(outcome, isA<Failed<LookupGateway>>());
  });
}
