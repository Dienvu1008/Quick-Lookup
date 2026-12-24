import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/testing.dart' show Sample;
import 'package:quicklookup/core/sdk/lookup_gateway.dart';
import 'package:quicklookup/core/sdk/outcome.dart';
import 'package:quicklookup/core/sdk/views.dart';

import '../support/sample_packs.dart';

Future<LookupGateway> _open(Directory packs, Directory data) async =>
    (await LookupGateway.open(
              packDirectory: packs,
              dataDirectory: data,
              appVersion: 'test',
            )
            as Ready<LookupGateway>)
        .value;

T _ready<T>(Outcome<T> o) => (o as Ready<T>).value;

void main() {
  late SampleBundle bundle;
  setUp(() async => bundle = await SampleBundle.create());
  tearDown(() => bundle.dispose());

  test('save, note, tags, collections and remove', () async {
    final gw = await _open(bundle.packs, bundle.data);
    addTearDown(gw.close);
    final u = gw.userData;
    final id = _ready(await u.save(Sample.houseSense));
    expect(_ready(await u.save(Sample.houseSense)), id, reason: 'idempotent');

    await u.setNote(id, '  my note ');
    await u.addTag(id, 'b1');
    await u.addTag(id, 'home');
    expect(await u.addTag(id, '  '), isA<Unavailable<void>>());
    final c = _ready(await u.createCollection('Week 1'));
    await u.setInCollection(id, c, member: true);

    final item = _ready(await u.savedItems()).single;
    expect(item.headword, 'house');
    expect(item.definition, 'a building to live in');
    expect(item.note, 'my note');
    expect(item.tags, ['b1', 'home']);
    expect(item.location?.headword, 'house');
    expect(item.location?.language, 'en');
    expect(_ready(await u.collections()).single.itemIds, {id});

    await u.removeTag(id, 'b1');
    await u.renameCollection(c, 'Week 2');
    expect(_ready(await u.collections()).single.name, 'Week 2');
    await u.setInCollection(id, c, member: false);
    expect(_ready(await u.collections()).single.itemIds, isEmpty);
    await u.remove(id);
    expect(_ready(await u.savedItems()), isEmpty);
    await u.deleteCollection(c);
    expect(_ready(await u.collections()), isEmpty);
  });

  test('user data survives a restart and a re-installed pack set', () async {
    var gw = await _open(bundle.packs, bundle.data);
    final u = gw.userData;
    final id = _ready(await u.save(Sample.houseSense));
    await u.addTag(id, 'kept');
    await u.recordLookup(
      lexemeId: Sample.houseLexeme,
      query: 'house',
      language: 'en',
    );
    await gw.close();

    // Restart.
    gw = await _open(bundle.packs, bundle.data);
    expect(_ready(await gw.userData.savedItems()).single.tags, ['kept']);
    expect(_ready(await gw.userData.history()), hasLength(1));
    await gw.close();

    // Repair or update: new pack files, same data directory.
    final fresh = await SampleBundle.create();
    addTearDown(fresh.dispose);
    gw = await _open(fresh.packs, bundle.data);
    addTearDown(gw.close);
    final item = _ready(await gw.userData.savedItems()).single;
    expect(item.tags, ['kept']);
    expect(item.isAvailable, isTrue);
  });

  test(
    'a saved sense missing from the installed packs keeps its snapshot',
    () async {
      var gw = await _open(bundle.packs, bundle.data);
      await gw.userData.save(Sample.houseSense);
      await gw.close();
      // "house" is in the English ext pack; remove that pack.
      final catalog =
          jsonDecode(
                File('${bundle.packs.path}/catalog.json').readAsStringSync(),
              )
              as Map;
      final ext = (catalog['packs'] as List)
          .cast<Map<String, Object?>>()
          .firstWhere((p) => (p['packId'] as String) == 'en-ext');
      File('${bundle.packs.path}/${ext['file']}').deleteSync();
      gw = await _open(bundle.packs, bundle.data);
      addTearDown(gw.close);
      final item = _ready(await gw.userData.savedItems()).single;
      expect(item.isAvailable, isFalse);
      expect(item.headword, 'house');
      expect(item.definition, 'a building to live in');
    },
  );

  test('history records, respects the switch, deletes and clears', () async {
    final gw = await _open(bundle.packs, bundle.data);
    addTearDown(gw.close);
    final u = gw.userData;
    expect(await u.historyEnabled(), isTrue);
    await u.recordLookup(
      lexemeId: Sample.lookLexeme,
      query: 'look',
      language: 'en',
      sentence: 'I look at the house.',
      kind: 'example',
    );
    final e = _ready(await u.history()).single;
    expect(e.query, 'look');
    expect(e.sentence, 'I look at the house.');
    expect(e.kind, 'example');
    expect(e.senseId, Sample.lookSense);

    await u.setHistoryEnabled(false);
    await u.recordLookup(
      lexemeId: Sample.houseLexeme,
      query: 'house',
      language: 'en',
    );
    expect(_ready(await u.history()), hasLength(1));
    await u.setHistoryEnabled(true);
    await u.recordLookup(
      lexemeId: Sample.houseLexeme,
      query: 'house',
      language: 'en',
    );
    final all = _ready(await u.history());
    expect(all.first.query, 'house', reason: 'newest first');
    await u.deleteHistoryEntry(all.first.id);
    expect(_ready(await u.history()), hasLength(1));
    await u.clearHistory();
    expect(_ready(await u.history()), isEmpty);
  });

  test(
    'A-07: a backup restores on a clean install with the same counts',
    () async {
      final gw = await _open(bundle.packs, bundle.data);
      final u = gw.userData;
      for (final s in [Sample.houseSense, Sample.lookSense, Sample.nhaSense]) {
        await u.save(s);
      }
      final c = _ready(await u.createCollection('Trip'));
      await u.setInCollection(
        _ready(await u.savedItems()).first.id,
        c,
        member: true,
      );
      final bytes = _ready(await u.exportBackup());
      final exported = (
        _ready(await u.savedItems()).length,
        _ready(await u.collections()).length,
      );
      await gw.close();

      final clean = await SampleBundle.create();
      addTearDown(clean.dispose);
      final gw2 = await _open(clean.packs, clean.data);
      addTearDown(gw2.close);
      expect(_ready(await gw2.userData.savedItems()), isEmpty);
      expect(await gw2.userData.restoreBackup(bytes), isA<Ready<void>>());
      final restored = (
        _ready(await gw2.userData.savedItems()).length,
        _ready(await gw2.userData.collections()).length,
      );
      expect(restored, exported);
      expect(exported, (3, 1));
      expect(
        _ready(await gw2.userData.collections()).single.itemIds,
        hasLength(1),
      );
    },
  );

  test('a file that is not a backup changes nothing', () async {
    final gw = await _open(bundle.packs, bundle.data);
    addTearDown(gw.close);
    await gw.userData.save(Sample.houseSense);
    final r = await gw.userData.restoreBackup(
      Uint8List.fromList(utf8.encode('not a database')),
    );
    expect(r, isA<Unavailable<void>>());
    expect((r as Unavailable).reason, 'bad-backup');
    expect(_ready(await gw.userData.savedItems()), hasLength(1));
  });

  test('bad ids are reported, not thrown', () async {
    final gw = await _open(bundle.packs, bundle.data);
    addTearDown(gw.close);
    expect(await gw.userData.save('!'), isA<Unavailable<String>>());
    expect(await gw.userData.senseLocation('nope'), isNull);
    expect(
      await gw.userData.save('sense_that_does_not_exist'),
      isNot(isA<Ready<String>>()),
    );
    expect(_ready(await gw.userData.savedItems()), isA<List<SavedItemView>>());
  });
}
