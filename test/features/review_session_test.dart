import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/sdk/views.dart';
import 'package:quicklookup/features/review/review_session.dart';

FlashcardView _card(String id, DateTime due) => FlashcardView(
  id: id,
  savedItemId: 'item-$id',
  front: 'front $id',
  back: 'back $id',
  dueAt: due,
  language: 'en',
);

void main() {
  var now = DateTime.utc(2027, 1, 10, 9);
  DateTime clock() => now;
  setUp(() => now = DateTime.utc(2027, 1, 10, 9));

  /// A session over [cards]. [next] says when a rated card is due again;
  /// null makes saving the rating fail.
  ReviewSessionController session(
    List<FlashcardView> cards, {
    Duration? Function(String id, ReviewGrade grade)? next,
    int limit = 50,
    List<int>? limits,
  }) => ReviewSessionController(
    clock: clock,
    limit: limit,
    loadDue: (at, max) async {
      limits?.add(max);
      return cards.where((c) => !c.dueAt.isAfter(at)).toList();
    },
    rate: (card, grade, at) async {
      final delay = (next ?? (_, _) => const Duration(days: 3))(card.id, grade);
      if (delay == null) return null;
      return _card(card.id, at.add(delay));
    },
  );

  test('no due cards: the session is done at once', () async {
    final s = session([]);
    await s.start();
    expect(s.phase, ReviewPhase.done);
    expect(s.reviewed, 0);
  });

  test('question, answer, rating, next card', () async {
    final s = session([_card('a', now), _card('b', now)]);
    await s.start();
    expect(s.phase, ReviewPhase.question);
    expect(s.current!.id, 'a');
    expect(s.remaining, 2);

    s.reveal();
    expect(s.phase, ReviewPhase.answer);
    await s.answer(ReviewGrade.good);
    expect(s.phase, ReviewPhase.question);
    expect(s.current!.id, 'b');
    expect(s.reviewed, 1);
    expect(s.remaining, 1);

    s.reveal();
    await s.answer(ReviewGrade.easy);
    expect(s.phase, ReviewPhase.done);
    expect(s.reviewed, 2);
    expect(s.again, 0);
  });

  test('a rating before the answer is shown is ignored', () async {
    final s = session([_card('a', now)]);
    await s.start();
    await s.answer(ReviewGrade.good);
    expect(s.phase, ReviewPhase.question);
    expect(s.reviewed, 0);
  });

  test('a card that comes back in minutes stays in the session', () async {
    final s = session(
      [_card('a', now)],
      next: (_, grade) => grade == ReviewGrade.again
          ? const Duration(minutes: 1)
          : const Duration(days: 2),
    );
    await s.start();
    s.reveal();
    await s.answer(ReviewGrade.again);
    expect(s.again, 1);
    expect(s.phase, ReviewPhase.waiting);
    expect(s.nextDueAt, now.add(const Duration(minutes: 1)));
    expect(s.remaining, 1);

    // Not yet: the clock has not reached the due time.
    now = now.add(const Duration(seconds: 30));
    s.tick();
    expect(s.phase, ReviewPhase.waiting);

    now = now.add(const Duration(seconds: 31));
    s.tick();
    expect(s.phase, ReviewPhase.question);
    expect(s.current!.id, 'a');

    s.reveal();
    await s.answer(ReviewGrade.good);
    expect(s.phase, ReviewPhase.done);
    expect(s.reviewed, 2);
  });

  test('other due cards are shown while one waits for its step', () async {
    final s = session(
      [_card('a', now), _card('b', now)],
      next: (id, _) =>
          id == 'a' ? const Duration(minutes: 10) : const Duration(days: 4),
    );
    await s.start();
    s.reveal();
    await s.answer(ReviewGrade.good); // a comes back in 10 minutes
    expect(s.current!.id, 'b');
    s.reveal();
    await s.answer(ReviewGrade.good);
    expect(s.phase, ReviewPhase.waiting);
    expect(s.remaining, 1);
  });

  test('finish ends the session and leaves waiting cards for later', () async {
    final s = session([
      _card('a', now),
    ], next: (_, _) => const Duration(minutes: 10));
    await s.start();
    s.reveal();
    await s.answer(ReviewGrade.good);
    expect(s.phase, ReviewPhase.waiting);
    s.finish();
    expect(s.phase, ReviewPhase.done);
    expect(s.remaining, 0);
    expect(s.reviewed, 1);
  });

  test('a rating that cannot be saved keeps the card on screen', () async {
    var fail = true;
    final s = session([
      _card('a', now),
    ], next: (_, _) => fail ? null : const Duration(days: 1));
    await s.start();
    s.reveal();
    await s.answer(ReviewGrade.good);
    expect(s.saveFailed, isTrue);
    expect(s.phase, ReviewPhase.answer);
    expect(s.current!.id, 'a');
    expect(s.reviewed, 0);

    fail = false;
    await s.answer(ReviewGrade.good);
    expect(s.saveFailed, isFalse);
    expect(s.phase, ReviewPhase.done);
    expect(s.reviewed, 1);
  });

  test('a rating that throws keeps the card and can be retried', () async {
    var calls = 0;
    final s = ReviewSessionController(
      clock: clock,
      loadDue: (_, _) async => [_card('a', now)],
      rate: (card, grade, at) async {
        calls++;
        if (calls == 1) throw StateError('disk full');
        return _card(card.id, at.add(const Duration(days: 1)));
      },
    );
    await s.start();
    s.reveal();
    await s.answer(ReviewGrade.good);
    expect(s.saveFailed, isTrue);
    expect(s.phase, ReviewPhase.answer);
    await s.answer(ReviewGrade.good);
    expect(s.phase, ReviewPhase.done);
    expect(calls, 2);
  });

  test('a second rating while the first is saved is ignored', () async {
    var calls = 0;
    final s = session(
      [_card('a', now)],
      next: (_, _) {
        calls++;
        return const Duration(days: 1);
      },
    );
    await s.start();
    s.reveal();
    final first = s.answer(ReviewGrade.good);
    final second = s.answer(ReviewGrade.easy);
    await Future.wait([first, second]);
    expect(calls, 1);
    expect(s.reviewed, 1);
  });

  test('no notification after dispose', () async {
    final s = session([_card('a', now)]);
    final started = s.start();
    s.dispose();
    await started; // Must not throw.
  });

  test('the session asks for at most its limit', () async {
    final limits = <int>[];
    final s = session([_card('a', now)], limit: 7, limits: limits);
    await s.start();
    expect(limits, [7]);
  });

  test('notifies listeners on every change', () async {
    final s = session([_card('a', now)]);
    var calls = 0;
    s.addListener(() => calls++);
    await s.start();
    s.reveal();
    await s.answer(ReviewGrade.good);
    expect(calls, greaterThanOrEqualTo(3));
  });
}
