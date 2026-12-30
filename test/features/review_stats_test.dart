import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/storage/review_journal.dart';
import 'package:quicklookup/features/stats/review_stats.dart';

var _n = 0;

/// A rating at [at] (UTC) made on a device [offset] minutes from UTC.
ReviewEvent _e(DateTime at, {int offset = 0, String grade = 'good'}) =>
    ReviewEvent(
      id: 'h${_n++}',
      cardId: 'c',
      savedItemId: 'i',
      grade: grade,
      at: at,
      utcOffsetMinutes: offset,
      nextDueAt: at.add(const Duration(days: 1)),
    );

DateTime _day(int d, [int h = 12]) => DateTime.utc(2027, 3, d, h);

/// The device clock on day [d] of March 2027, local time.
DateTime _now(int d, [int h = 12]) => DateTime(2027, 3, d, h);

void main() {
  test('no events: zeros, no start day', () {
    final s = ReviewStats.compute(const [], now: _now(10), goal: 5);
    expect(s.total, 0);
    expect(s.today, 0);
    expect(s.currentStreak, 0);
    expect(s.longestStreak, 0);
    expect(s.since, isNull);
    expect(s.recent, hasLength(30));
    expect(s.recent.every((d) => d.reviews == 0), isTrue);
  });

  test('today, total, goal and days the goal was met', () {
    final s = ReviewStats.compute(
      [
        for (var i = 0; i < 3; i++) _e(_day(9)),
        for (var i = 0; i < 5; i++)
          _e(_day(10), grade: i == 0 ? 'again' : 'good'),
      ],
      now: _now(10, 20),
      goal: 5,
    );
    expect(s.total, 8);
    expect(s.today, 5);
    expect(s.goalMetToday, isTrue);
    expect(s.daysGoalMet, 1);
    expect(s.again, 1);
    expect(s.since, DateTime.utc(2027, 3, 9));
    expect(s.recent.last.reviews, 5);
    expect(s.recent[s.recent.length - 2].reviews, 3);
  });

  test('the streak lasts until the day is over', () {
    final events = [_e(_day(7)), _e(_day(8)), _e(_day(9))];
    // Nothing yet on the 10th: the streak of 3 still counts.
    expect(
      ReviewStats.compute(events, now: _now(10), goal: 1).currentStreak,
      3,
    );
    // A rating on the 10th extends it.
    expect(
      ReviewStats.compute(
        [...events, _e(_day(10))],
        now: _now(10),
        goal: 1,
      ).currentStreak,
      4,
    );
    // A day without ratings ends it.
    expect(
      ReviewStats.compute(events, now: _now(11), goal: 1).currentStreak,
      0,
    );
  });

  test('longest streak across a gap', () {
    final s = ReviewStats.compute(
      [
        _e(_day(1)),
        _e(_day(2)),
        _e(_day(3)),
        _e(_day(4)),
        _e(_day(6)),
        _e(_day(7)),
      ],
      now: _now(7),
      goal: 1,
    );
    expect(s.longestStreak, 4);
    expect(s.currentStreak, 2);
  });

  test('the local day comes from the offset stored with each rating', () {
    // 23:30 UTC on the 9th is already the 10th in Hanoi (UTC+7).
    final late = _e(DateTime.utc(2027, 3, 9, 23, 30), offset: 7 * 60);
    expect(late.localDay, DateTime.utc(2027, 3, 10));
    // 01:00 UTC on the 10th is still the 9th in New York (UTC-5).
    final early = _e(DateTime.utc(2027, 3, 10, 1), offset: -5 * 60);
    expect(early.localDay, DateTime.utc(2027, 3, 9));
  });

  test('a daylight saving change does not split or merge days', () {
    // Berlin: on 28 March 2027 at 01:00 UTC the offset goes from +1 to +2.
    final before = _e(DateTime.utc(2027, 3, 27, 22, 30), offset: 60);
    final after = _e(DateTime.utc(2027, 3, 28, 22, 30), offset: 120);
    expect(before.localDay, DateTime.utc(2027, 3, 27));
    expect(after.localDay, DateTime.utc(2027, 3, 29));
    final s = ReviewStats.compute(
      [before, after],
      now: DateTime(2027, 3, 29, 8),
      goal: 1,
    );
    expect(s.longestStreak, 1, reason: '27th and 29th are not consecutive');
  });

  test('ratings of a collection in the last 7 days', () {
    ReviewEvent of(String item, DateTime at) => ReviewEvent(
      id: 'x${_n++}',
      cardId: 'c',
      savedItemId: item,
      grade: 'good',
      at: at,
      utcOffsetMinutes: 0,
      nextDueAt: at,
    );
    final events = [
      of('a', _day(1)), // too old
      of('a', _day(4)),
      of('b', _day(9)),
      of('z', _day(9)), // other collection
    ];
    expect(reviewedInLast7Days(events, {'a', 'b'}, _now(10)), 2);
  });
}
