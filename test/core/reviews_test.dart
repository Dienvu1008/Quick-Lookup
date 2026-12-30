import 'dart:io';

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

  final t0 = DateTime.utc(2027, 1, 10, 9);

  test('a saved word becomes a card that is due at once', () async {
    final gw = await _open(bundle.packs, bundle.data);
    addTearDown(gw.close);
    final itemId = _ready(await gw.userData.save(Sample.houseSense));
    expect(await gw.reviews.hasCard(itemId), isFalse);
    expect(await gw.reviews.dueCount(t0), 0);

    _ready(await gw.reviews.enable(itemId));
    _ready(await gw.reviews.enable(itemId)); // idempotent
    expect(await gw.reviews.hasCard(itemId), isTrue);

    final due = _ready(await gw.reviews.due(t0));
    expect(due, hasLength(1));
    expect(due.single.front, 'house');
    expect(due.single.back, 'a building to live in');
    expect(due.single.savedItemId, itemId);
    expect(due.single.language, 'en');
  });

  test('FSRS schedules: learning steps in minutes, then days', () async {
    final gw = await _open(bundle.packs, bundle.data);
    addTearDown(gw.close);
    final itemId = _ready(await gw.userData.save(Sample.houseSense));
    _ready(await gw.reviews.enable(itemId));
    final card = _ready(await gw.reviews.due(t0)).single;

    // SM-2 would answer 1 day. FSRS keeps a new card in a minutes-long step.
    final first = _ready(await gw.reviews.rate(card.id, ReviewGrade.good, t0));
    expect(first.dueAt.isAfter(t0), isTrue);
    expect(first.dueAt.difference(t0), lessThan(const Duration(hours: 1)));
    expect(await gw.reviews.dueCount(t0), 0);
    expect(await gw.reviews.dueCount(first.dueAt), 1);

    // Once the steps are done the interval is counted in days.
    final t1 = first.dueAt;
    final second = _ready(await gw.reviews.rate(card.id, ReviewGrade.good, t1));
    expect(
      second.dueAt.difference(t1),
      greaterThanOrEqualTo(const Duration(hours: 12)),
    );
  });

  test('a better rating never comes back earlier', () async {
    final gw = await _open(bundle.packs, bundle.data);
    addTearDown(gw.close);
    final dues = <ReviewGrade, DateTime>{};
    for (final grade in ReviewGrade.values) {
      final itemId = _ready(await gw.userData.save(Sample.houseSense));
      _ready(await gw.reviews.enable(itemId));
      final card = _ready(await gw.reviews.due(t0)).single;
      dues[grade] = _ready(await gw.reviews.rate(card.id, grade, t0)).dueAt;
      // Removing the word removes its card, so each grade starts fresh.
      await gw.userData.remove(itemId);
    }
    expect(dues[ReviewGrade.again]!.isAfter(dues[ReviewGrade.hard]!), isFalse);
    expect(dues[ReviewGrade.hard]!.isAfter(dues[ReviewGrade.good]!), isFalse);
    expect(dues[ReviewGrade.good]!.isAfter(dues[ReviewGrade.easy]!), isFalse);
  });

  test('cards and their schedule survive a restart', () async {
    var gw = await _open(bundle.packs, bundle.data);
    final itemId = _ready(await gw.userData.save(Sample.houseSense));
    _ready(await gw.reviews.enable(itemId));
    final card = _ready(await gw.reviews.due(t0)).single;
    final rated = _ready(await gw.reviews.rate(card.id, ReviewGrade.good, t0));
    await gw.close();

    gw = await _open(bundle.packs, bundle.data);
    addTearDown(gw.close);
    expect(await gw.reviews.hasCard(itemId), isTrue);
    expect(await gw.reviews.dueCount(t0), 0);
    final again = _ready(await gw.reviews.due(rated.dueAt)).single;
    expect(again.id, card.id);
    expect(again.dueAt, rated.dueAt);
  });

  test('a backup restores cards and their schedule', () async {
    final gw = await _open(bundle.packs, bundle.data);
    addTearDown(gw.close);
    final itemId = _ready(await gw.userData.save(Sample.houseSense));
    _ready(await gw.reviews.enable(itemId));
    final card = _ready(await gw.reviews.due(t0)).single;
    final rated = _ready(await gw.reviews.rate(card.id, ReviewGrade.good, t0));
    final backup = _ready(await gw.userData.exportBackup());

    await gw.userData.remove(itemId);
    expect(await gw.reviews.hasCard(itemId), isFalse);

    _ready(await gw.userData.restoreBackup(backup));
    expect(await gw.reviews.hasCard(itemId), isTrue);
    expect(_ready(await gw.reviews.due(rated.dueAt)).single.id, card.id);
  });

  test('removing a saved word removes its card', () async {
    final gw = await _open(bundle.packs, bundle.data);
    addTearDown(gw.close);
    final itemId = _ready(await gw.userData.save(Sample.houseSense));
    _ready(await gw.reviews.enable(itemId));
    await gw.userData.remove(itemId);
    expect(await gw.reviews.dueCount(t0), 0);
  });

  test('enableAll adds only the words that have no card', () async {
    final gw = await _open(bundle.packs, bundle.data);
    addTearDown(gw.close);
    final first = _ready(await gw.userData.save(Sample.houseSense));
    _ready(await gw.reviews.enable(first));
    expect(_ready(await gw.reviews.enableAll()), 0);
    // A second saved sense without a card.
    _ready(await gw.userData.save(Sample.lookSense));
    expect(_ready(await gw.reviews.enableAll()), 1);
    expect(_ready(await gw.reviews.enableAll()), 0);
  });

  test('a collection reviews only its own words', () async {
    final gw = await _open(bundle.packs, bundle.data);
    addTearDown(gw.close);
    final house = _ready(await gw.userData.save(Sample.houseSense));
    final look = _ready(await gw.userData.save(Sample.lookSense));

    // Adding cards for the collection leaves the other word alone.
    expect(_ready(await gw.reviews.enableAll(only: {house})), 1);
    expect(await gw.reviews.hasCard(look), isFalse);

    _ready(await gw.reviews.enable(look));
    expect(_ready(await gw.reviews.due(t0)), hasLength(2));
    final onlyHouse = _ready(await gw.reviews.due(t0, only: {house}));
    expect(onlyHouse.single.savedItemId, house);
    expect(_ready(await gw.reviews.due(t0, only: {})), isEmpty);
  });

  test('bad ids are reported, not thrown', () async {
    final gw = await _open(bundle.packs, bundle.data);
    addTearDown(gw.close);
    expect(await gw.reviews.enable('nope'), isA<Unavailable<void>>());
    expect(
      await gw.reviews.rate('nope', ReviewGrade.good, t0),
      isA<Unavailable<FlashcardView>>(),
    );
    expect(await gw.reviews.hasCard('nope'), isFalse);
  });
}
