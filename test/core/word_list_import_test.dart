import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/testing.dart' show Sample;
import 'package:quicklookup/core/sdk/lookup_gateway.dart';
import 'package:quicklookup/core/sdk/outcome.dart';
import 'package:quicklookup/features/vocabulary/vocabulary_csv.dart';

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

List<int> _csv(String text) => utf8.encode(text);

void main() {
  group('parseCsv', () {
    test('plain fields, CRLF and LF, empty lines skipped', () {
      expect(parseCsv('a,b\r\nc,d\n\ne,f'), [
        ['a', 'b'],
        ['c', 'd'],
        ['e', 'f'],
      ]);
    });

    test('quoted commas, doubled quotes and line breaks', () {
      expect(parseCsv('"a, b","say ""hi""","two\r\nlines"\r\n'), [
        ['a, b', 'say "hi"', 'two\r\nlines'],
      ]);
    });

    test('empty fields and a byte order mark', () {
      expect(parseCsv('\uFEFFh1,h2,h3\r\n,x,\r\n'), [
        ['h1', 'h2', 'h3'],
        ['', 'x', ''],
      ]);
    });

    test('a quote inside an unquoted field is text', () {
      expect(parseCsv('say "hi" now,x\r\nnext,row\r\n'), [
        ['say "hi" now', 'x'],
        ['next', 'row'],
      ]);
    });

    test('an unclosed quote is an error, not a swallowed file', () {
      expect(() => parseCsv('"open,x\r\nnext,row'), throwsFormatException);
    });

    test('semicolon and tab separated files', () {
      const semi = 'headword;sense_id\r\n"a; b";s1\r\n';
      expect(detectCsvDelimiter(semi), ';');
      expect(parseCsv(semi, delimiter: ';'), [
        ['headword', 'sense_id'],
        ['a; b', 's1'],
      ]);
      expect(detectCsvDelimiter('a\tb\tc\r\n1,2\t3'), '\t');
      expect(detectCsvDelimiter('a,b\r\n'), ',');
    });

    test('UTF-8 with and without BOM, and UTF-16 with BOM', () {
      expect(decodeCsvBytes(utf8.encode('nhà')), 'nhà');
      expect(decodeCsvBytes([0xEF, 0xBB, 0xBF, ...utf8.encode('nhà')]), 'nhà');
      final le = [0xFF, 0xFE];
      final be = [0xFE, 0xFF];
      for (final u in 'nhà'.codeUnits) {
        le.addAll([u & 0xFF, u >> 8]);
        be.addAll([u >> 8, u & 0xFF]);
      }
      expect(decodeCsvBytes(le), 'nhà');
      expect(decodeCsvBytes(be), 'nhà');
      expect(decodeCsvBytes([0xC3, 0x28]), isNull);
    });

    test('reads back what the export writes', () {
      final bytes = vocabularyCsv(const [], const []);
      final rows = parseCsv(utf8.decode(bytes));
      expect(rows.single, vocabularyCsvColumns);
    });
  });

  group('importWordList', () {
    late SampleBundle bundle;
    setUp(() async => bundle = await SampleBundle.create());
    tearDown(() => bundle.dispose());

    test(
      'an export imports into an empty app with tags, note, collections',
      () async {
        // Export from one data folder ...
        var gw = await _open(bundle.packs, bundle.data);
        final u = gw.userData;
        final id = _ready(await u.save(Sample.houseSense));
        await u.addTag(id, 'home');
        await u.setNote(id, 'to revise, soon');
        final c = _ready(await u.createCollection('Trip'));
        await u.setInCollection(id, c, member: true);
        _ready(await u.save(Sample.lookSense));
        final csv = vocabularyCsv(
          _ready(await u.savedItems()),
          _ready(await u.collections()),
        );
        await gw.close();

        // ... into a fresh one.
        final fresh = Directory('${bundle.root.path}/fresh')..createSync();
        gw = await _open(bundle.packs, fresh);
        addTearDown(gw.close);
        final result = _ready(await importWordList(gw.userData, csv));
        expect(result.added, 2);
        expect(result.updated, 0);
        expect(result.skipped, 0);

        final items = _ready(await gw.userData.savedItems());
        final house = items.singleWhere((i) => i.senseId == Sample.houseSense);
        expect(house.tags, ['home']);
        expect(house.note, 'to revise, soon');
        final collections = _ready(await gw.userData.collections());
        expect(collections.single.name, 'Trip');
        expect(collections.single.itemIds, {house.id});
      },
    );

    test('importing twice adds nothing; existing notes are kept', () async {
      final gw = await _open(bundle.packs, bundle.data);
      addTearDown(gw.close);
      final u = gw.userData;
      final id = _ready(await u.save(Sample.houseSense));
      await u.setNote(id, 'mine');
      final csv = _csv(
        'headword,sense_id,tags,note,collections\r\n'
        'house,${Sample.houseSense},b1; home,theirs,Week 1\r\n',
      );

      final first = _ready(await importWordList(u, csv));
      expect((first.added, first.updated, first.skipped), (0, 1, 0));
      final second = _ready(await importWordList(u, csv));
      expect((second.added, second.updated, second.skipped), (0, 1, 0));

      final item = _ready(await u.savedItems()).single;
      expect(item.note, 'mine');
      expect(item.tags, ['b1', 'home']);
      final collections = _ready(await u.collections());
      expect(collections, hasLength(1), reason: 'Week 1 created once');
    });

    test('unknown and missing sense ids are skipped, not guessed', () async {
      final gw = await _open(bundle.packs, bundle.data);
      addTearDown(gw.close);
      final csv = _csv(
        'headword,sense_id\r\n'
        'house,sense_from_another_dataset\r\n'
        'nhà,\r\n'
        'look,${Sample.lookSense}\r\n',
      );
      final r = _ready(await importWordList(gw.userData, csv));
      expect((r.added, r.updated, r.skipped), (1, 0, 2));
    });

    test('formula-guarded values and a semicolon file import', () async {
      final gw = await _open(bundle.packs, bundle.data);
      addTearDown(gw.close);
      final csv = _csv(
        'headword;sense_id;tags;note\r\n'
        "house;${Sample.houseSense};\"'-suffix; home\";'=not a formula\r\n",
      );
      final r = _ready(await importWordList(gw.userData, csv));
      expect((r.added, r.updated, r.skipped, r.incomplete), (1, 0, 0, 0));
      final item = _ready(await gw.userData.savedItems()).single;
      expect(item.tags, ['-suffix', 'home']);
      expect(item.note, '=not a formula');
    });

    test('the same meaning twice in one file is added once', () async {
      final gw = await _open(bundle.packs, bundle.data);
      addTearDown(gw.close);
      final csv = _csv(
        'sense_id,tags,note\r\n'
        '${Sample.houseSense},a,first\r\n'
        '${Sample.houseSense},b,second\r\n',
      );
      final r = _ready(await importWordList(gw.userData, csv));
      expect((r.added, r.updated), (1, 1));
      final item = _ready(await gw.userData.savedItems()).single;
      expect(item.tags, ['a', 'b']);
      expect(item.note, 'first', reason: 'a note is written only once');
    });

    test('a file without a sense_id column is refused', () async {
      final gw = await _open(bundle.packs, bundle.data);
      addTearDown(gw.close);
      expect(
        await importWordList(gw.userData, _csv('front,back\r\nhouse,nhà\r\n')),
        isA<Unavailable<WordListImport>>(),
      );
      expect(
        await importWordList(gw.userData, [0xC3, 0x28]),
        isA<Unavailable<WordListImport>>(),
        reason: 'not UTF-8',
      );
      expect(_ready(await gw.userData.savedItems()), isEmpty);
    });
  });
}
