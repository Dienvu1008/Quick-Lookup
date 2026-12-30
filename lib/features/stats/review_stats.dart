import '../../core/storage/review_journal.dart';

/// Ratings made on one local calendar day.
final class DayActivity {
  const DayActivity(this.day, this.reviews);

  /// Midnight UTC of the local date (a date, not an instant).
  final DateTime day;
  final int reviews;
}

/// Statistics computed from the review journal alone. Pure: the same
/// events, clock and goal always give the same numbers.
final class ReviewStats {
  const ReviewStats({
    required this.total,
    required this.today,
    required this.goal,
    required this.currentStreak,
    required this.longestStreak,
    required this.daysGoalMet,
    required this.recent,
    required this.since,
    required this.again,
  });

  /// Every rating in the journal.
  final int total;

  /// Ratings made today, local time.
  final int today;

  /// Daily goal in ratings.
  final int goal;

  /// Days in a row with at least one rating, ending today, or yesterday
  /// when nothing was reviewed yet today (the streak is not lost before
  /// the day is over).
  final int currentStreak;
  final int longestStreak;

  /// Days on which the goal was reached.
  final int daysGoalMet;

  /// The last days, oldest first, including days without ratings.
  final List<DayActivity> recent;

  /// Local day of the first recorded rating; null when there is none.
  /// Statistics start here: ratings made before the journal existed are
  /// not known.
  final DateTime? since;

  /// "Again" ratings among [total].
  final int again;

  bool get goalMetToday => today >= goal;

  static ReviewStats compute(
    List<ReviewEvent> events, {
    required DateTime now,
    required int goal,
    int recentDays = 30,
  }) {
    final perDay = <DateTime, int>{};
    for (final e in events) {
      perDay[e.localDay] = (perDay[e.localDay] ?? 0) + 1;
    }
    final local = now.toLocal();
    final today = DateTime.utc(local.year, local.month, local.day);
    DateTime back(DateTime d, int n) =>
        DateTime.utc(d.year, d.month, d.day - n);

    var current = 0;
    var cursor = (perDay[today] ?? 0) > 0 ? today : back(today, 1);
    while ((perDay[cursor] ?? 0) > 0) {
      current++;
      cursor = back(cursor, 1);
    }

    final days = perDay.keys.toList()..sort();
    var longest = 0, run = 0;
    DateTime? previous;
    for (final d in days) {
      run = previous != null && back(d, 1) == previous ? run + 1 : 1;
      if (run > longest) longest = run;
      previous = d;
    }

    return ReviewStats(
      total: events.length,
      today: perDay[today] ?? 0,
      goal: goal,
      currentStreak: current,
      longestStreak: longest,
      daysGoalMet: perDay.values.where((n) => n >= goal).length,
      recent: [
        for (var i = recentDays - 1; i >= 0; i--)
          DayActivity(back(today, i), perDay[back(today, i)] ?? 0),
      ],
      since: days.isEmpty ? null : days.first,
      again: events.where((e) => e.grade == 'again').length,
    );
  }
}

/// Review progress of one collection.
final class CollectionProgress {
  const CollectionProgress({
    required this.collectionId,
    required this.name,
    required this.words,
    required this.cards,
    required this.due,
    required this.reviewedLast7Days,
  });
  final String collectionId;
  final String name;
  final int words;
  final int cards;
  final int due;

  /// Ratings of this collection's words in the last 7 local days,
  /// whichever review they were made in.
  final int reviewedLast7Days;
}

/// Ratings of [itemIds] in the 7 local days ending today.
int reviewedInLast7Days(
  List<ReviewEvent> events,
  Set<String> itemIds,
  DateTime now,
) {
  final local = now.toLocal();
  final first = DateTime.utc(local.year, local.month, local.day - 6);
  return events
      .where(
        (e) => itemIds.contains(e.savedItemId) && !e.localDay.isBefore(first),
      )
      .length;
}
