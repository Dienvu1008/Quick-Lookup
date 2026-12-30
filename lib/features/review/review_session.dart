import 'package:flutter/foundation.dart';

import '../../core/sdk/views.dart';

enum ReviewPhase {
  /// Cards are being read.
  loading,

  /// The front of a card is shown.
  question,

  /// The back is shown and the user rates the recall.
  answer,

  /// Every remaining card is in a learning step and not yet due.
  waiting,

  /// Nothing left to review in this session.
  done,
}

/// One review session: the cards due at the start, plus the cards that come
/// back during it. FSRS puts a new or forgotten card a few minutes ahead
/// (learning steps), so a rated card whose new due time is within
/// [learningWindow] stays in the session and is shown again when due.
///
/// Holds no scheduling logic. `rate` stores the rating in the SDK and
/// returns the card with its new due time. The clock is injected.
class ReviewSessionController extends ChangeNotifier {
  ReviewSessionController({
    required this.loadDue,
    required this.rate,
    DateTime Function()? clock,
    this.limit = 50,
    this.learningWindow = const Duration(minutes: 30),
  }) : _clock = clock ?? DateTime.now;

  final Future<List<FlashcardView>> Function(DateTime now, int limit) loadDue;

  /// Returns the card with its new due time, or null when the rating could
  /// not be stored.
  final Future<FlashcardView?> Function(
    FlashcardView card,
    ReviewGrade grade,
    DateTime now,
  )
  rate;
  final DateTime Function() _clock;

  /// The most cards taken at the start; the rest stay due for the next
  /// session.
  final int limit;
  final Duration learningWindow;

  final List<FlashcardView> _queue = [];
  ReviewPhase _phase = ReviewPhase.loading;
  FlashcardView? _current;
  DateTime? _nextDueAt;
  int _reviewed = 0;
  int _again = 0;
  bool _saveFailed = false;
  bool _busy = false;
  bool _disposed = false;

  ReviewPhase get phase => _phase;

  /// The card being asked or answered.
  FlashcardView? get current => _current;

  /// When the next card is due, while [phase] is `waiting`.
  DateTime? get nextDueAt => _nextDueAt;

  /// Ratings stored in this session.
  int get reviewed => _reviewed;

  /// How many of them were "again".
  int get again => _again;

  /// Cards still to do, including the current one and cards not yet due.
  int get remaining => _queue.length;

  /// True after a rating could not be stored. The card stays on screen.
  bool get saveFailed => _saveFailed;

  Future<void> start() async {
    _phase = ReviewPhase.loading;
    _busy = false;
    _saveFailed = false;
    _notify();
    final cards = await loadDue(_clock(), limit);
    if (_disposed) return;
    _queue
      ..clear()
      ..addAll(cards);
    _advance();
  }

  /// Shows the back of the current card.
  void reveal() {
    if (_phase != ReviewPhase.question) return;
    _phase = ReviewPhase.answer;
    _notify();
  }

  /// Rates the current card and moves on.
  Future<void> answer(ReviewGrade grade) async {
    final card = _current;
    if (_phase != ReviewPhase.answer || card == null || _busy) return;
    _busy = true;
    final now = _clock();
    FlashcardView? updated;
    try {
      updated = await rate(card, grade, now);
    } catch (_) {
      updated = null;
    } finally {
      _busy = false;
    }
    if (_disposed) return;
    if (updated == null) {
      _saveFailed = true;
      _notify();
      return;
    }
    _saveFailed = false;
    _queue.removeWhere((c) => c.id == card.id);
    _reviewed++;
    if (grade == ReviewGrade.again) _again++;
    if (updated.dueAt.difference(now) < learningWindow) _queue.add(updated);
    _advance();
  }

  /// Call about once a second: shows the next card when its time has come.
  void tick() {
    if (_phase == ReviewPhase.waiting) _advance();
  }

  /// Ends the session with the cards that are not due yet.
  void finish() {
    _queue.clear();
    _current = null;
    _nextDueAt = null;
    _phase = ReviewPhase.done;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _advance() {
    final now = _clock();
    final due = _queue.where((c) => !c.dueAt.isAfter(now));
    if (due.isNotEmpty) {
      _current = due.first;
      _nextDueAt = null;
      _phase = ReviewPhase.question;
    } else if (_queue.isNotEmpty) {
      _current = null;
      _nextDueAt = _queue
          .map((c) => c.dueAt)
          .reduce((a, b) => a.isBefore(b) ? a : b);
      _phase = ReviewPhase.waiting;
    } else {
      _current = null;
      _nextDueAt = null;
      _phase = ReviewPhase.done;
    }
    _notify();
  }
}
