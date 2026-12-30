import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/testing.dart' show Sample;
import 'package:quicklookup/core/sdk/lookup_gateway.dart';
import 'package:quicklookup/core/sdk/outcome.dart';
import 'package:quicklookup/core/sdk/views.dart';
import 'package:quicklookup/core/storage/backup_bundle.dart';
import 'package:quicklookup/core/storage/review_journal.dart';

import '../support/sample_packs.dart';

ReviewEvent _event(String id, {DateTime? at}) => ReviewEvent(
  id: id,
  cardId: 'card',
  savedItemId: 'item',
  grade: 'good',
  at: at ?? DateTime.utc(2027, 1, 10, 9),
  utcOffsetMinutes: 420,
  nextDueAt: DateTime.utc(2027, 1, 12),
  collectionId: 'col',
);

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
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ql_journal_'));
  tearDown(() => dir.deleteSync(recursive: true));

  group('ReviewJournal', () {
    test('events round-trip; the same id is stored once', () async {
      final j = ReviewJournal(File('${dir.path}/review_journal.jsonl'));
      expect(await j.events(), isEmpty);
      await j.append(_event('a'));
      await j.append(_event('a'));
      await j.append(_event('b', at: DateTime.utc(2027, 1, 9)));
      final events = await j.events();
      expect([for (final e in events) e.id], ['b', 'a'], reason: 'by time');
      final a = events.last;
      expect(a.grade, 'good');
      expect(a.utcOffsetMinutes, 420);
      expect(a.collectionId, 'col');
      expect(a.nextDueAt, DateTime.utc(2027, 1, 12));
      // A new journal object on the same file still knows the ids.
      final again = ReviewJournal(j.file);
      await again.append(_event('a'));
      expect(await again.events(), hasLength(2));
      expect(j.file.readAsLinesSync(), hasLength(2));
    });

    test('a cut or unknown line is skipped, the rest is read', () async {
      final file = File('${dir.path}/review_journal.jsonl')
        ..writeAsStringSync(
          '${jsonEncode(_event('a').toJson())}\n'
          '{"v":2,"id":"future"}\n'
          'not json\n'
          '{"v":1,"id":"b","card":"c"', // cut by a crash
        );
      final events = await ReviewJournal(file).events();
      expect([for (final e in events) e.id], ['a']);
    });
  });

  group('BackupBundle', () {
    test('format 2 round-trips both parts', () {
      final db = Uint8List.fromList(List.generate(300, (i) => i % 256));
      final journal = Uint8List.fromList(utf8.encode('line\n'));
      final parts = BackupBundle.unpack(
        BackupBundle.pack(
          BackupParts(userDatabase: db, reviewJournal: journal),
        ),
      );
      expect(parts.userDatabase, db);
      expect(parts.reviewJournal, journal);
    });

    test('anything else is format 1: the database alone', () {
      final old = Uint8List.fromList(utf8.encode('SQLite format 3\u0000...'));
      final parts = BackupBundle.unpack(old);
      expect(parts.userDatabase, old);
      expect(parts.reviewJournal, isNull);
    });

    test('a damaged format 2 file is refused', () {
      final good = BackupBundle.pack(
        BackupParts(userDatabase: Uint8List(10), reviewJournal: Uint8List(5)),
      );
      expect(
        () => BackupBundle.unpack(
          Uint8List.sublistView(good, 0, good.length - 3),
        ),
        throwsFormatException,
      );
      expect(
        () => BackupBundle.unpack(
          Uint8List.fromList(ascii.encode('QLBACKUP 2\n{x')),
        ),
        throwsFormatException,
      );
    });
  });

  group('with the SDK', () {
    late SampleBundle bundle;
    setUp(() async => bundle = await SampleBundle.create());
    tearDown(() => bundle.dispose());
    final t0 = DateTime.utc(2027, 1, 10, 9);

    test('each stored rating is journaled with its collection', () async {
      final gw = await _open(bundle.packs, bundle.data);
      addTearDown(gw.close);
      final item = _ready(await gw.userData.save(Sample.houseSense));
      _ready(await gw.reviews.enable(item));
      final card = _ready(await gw.reviews.due(t0)).single;
      final rated = _ready(
        await gw.reviews.rate(
          card.id,
          ReviewGrade.again,
          t0,
          collectionId: 'c1',
        ),
      );
      final events = await gw.journal.events();
      expect(events, hasLength(1));
      expect(events.single.cardId, card.id);
      expect(events.single.savedItemId, item);
      expect(events.single.grade, 'again');
      expect(events.single.at, t0);
      expect(events.single.nextDueAt.isAtSameMomentAs(rated.dueAt), isTrue);
      expect(events.single.collectionId, 'c1');
      // A failed rating (unknown card) journals nothing.
      await gw.reviews.rate('nope', ReviewGrade.good, t0);
      expect(await gw.journal.events(), hasLength(1));
    });

    test(
      'backup and restore carry the journal; an old backup keeps it',
      () async {
        final gw = await _open(bundle.packs, bundle.data);
        addTearDown(gw.close);
        final item = _ready(await gw.userData.save(Sample.houseSense));
        _ready(await gw.reviews.enable(item));
        final card = _ready(await gw.reviews.due(t0)).single;
        _ready(await gw.reviews.rate(card.id, ReviewGrade.good, t0));
        final backup = _ready(await gw.userData.exportBackup());
        expect(ascii.decode(backup.sublist(0, 10)), 'QLBACKUP 2');

        // A later rating, then the restore brings back the journal of the
        // backup together with the cards.
        final later = _ready(
          await gw.reviews.due(t0.add(const Duration(days: 30))),
        );
        _ready(
          await gw.reviews.rate(
            later.single.id,
            ReviewGrade.easy,
            t0.add(const Duration(days: 30)),
          ),
        );
        expect(await gw.journal.events(), hasLength(2));
        _ready(await gw.userData.restoreBackup(backup));
        expect(await gw.journal.events(), hasLength(1));
        expect(await gw.reviews.hasCard(item), isTrue);

        // A format 1 backup (database only) replaces the cards but keeps
        // the journal: those ratings were really made.
        final v1 = BackupBundle.unpack(backup).userDatabase;
        _ready(
          await gw.reviews.rate(
            card.id,
            ReviewGrade.hard,
            t0.add(const Duration(days: 31)),
          ),
        );
        expect(await gw.journal.events(), hasLength(2));
        _ready(await gw.userData.restoreBackup(v1));
        expect(await gw.journal.events(), hasLength(2));

        // A damaged backup changes nothing.
        expect(
          await gw.userData.restoreBackup(
            Uint8List.fromList(ascii.encode('QLBACKUP 2\n{broken')),
          ),
          isA<Unavailable<void>>(),
        );
        expect(await gw.journal.events(), hasLength(2));
      },
    );
  });
}
