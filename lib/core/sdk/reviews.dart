import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

import '../storage/review_journal.dart';
import 'outcome.dart';
import 'result_outcome.dart';
import 'user_data.dart';
import 'views.dart';

/// Flashcards of saved words and their reviews, scheduled by the SDK with
/// FSRS (ADR 0007). The app adds no scheduling code. Created by
/// `LookupGateway`.
final class Reviews {
  Reviews(this._sdk, this._userData, this._logger, this._journal);

  final LexiconSdk _sdk;
  final UserData _userData;
  final LkpLogger _logger;
  final ReviewJournal _journal;

  SdkLearning get _l => _sdk.learning;

  StableId? _id(String id) => StableId.parse(id).valueOrNull;

  /// Whether the saved item already has a flashcard.
  Future<bool> hasCard(String itemId) async {
    final id = _id(itemId);
    if (id == null) return false;
    return (await _l.getFlashcard(id)) is Success;
  }

  /// Creates the flashcard of a saved item; the card is due at once. Does
  /// nothing when the item already has one.
  Future<Outcome<void>> enable(String itemId) async {
    final id = _id(itemId);
    if (id == null) return const Unavailable('invalid');
    return switch (outcomeOfResult(await _l.enableFlashcard(id), _logger)) {
      Ready() => const Ready(null),
      Unavailable(:final reason) => Unavailable(reason),
      Failed(:final message) => Failed(message),
    };
  }

  /// Creates flashcards for every saved item that has none, or only for the
  /// items in [only]. Returns how many were created.
  Future<Outcome<int>> enableAll({Set<String>? only}) async {
    final items = await _l.listSavedItems();
    if (items case Failure()) {
      return outcomeOfResult(items, _logger).castTo();
    }
    var created = 0;
    for (final item in items.valueOrNull!) {
      if (only != null && !only.contains(item.id.value)) continue;
      if (await hasCard(item.id.value)) continue;
      if ((await _l.enableFlashcard(item.id)) is Success) created++;
    }
    return Ready(created);
  }

  /// Cards due at [now], earliest first. At most [limit] when it is above 0;
  /// only the cards of the saved items in [only] when given.
  Future<Outcome<List<FlashcardView>>> due(
    DateTime now, {
    int limit = 0,
    Set<String>? only,
  }) async {
    final r = await _l.getDueFlashcards(now);
    if (r case Failure()) return outcomeOfResult(r, _logger).castTo();
    final cards = [
      for (final c in r.valueOrNull!)
        if (only == null || only.contains(c.savedItemId.value)) c,
    ];
    final taken = limit > 0 ? cards.take(limit) : cards;
    return Ready([for (final c in taken) await _view(c)]);
  }

  /// How many cards exist, due or not (optionally only of [only]).
  Future<int> cardCount({Set<String>? only}) async {
    // The SDK lists cards only by due time; every card is due by year 9999.
    final all =
        (await _l.getDueFlashcards(DateTime.utc(9999))).valueOrNull ?? const [];
    return only == null
        ? all.length
        : all.where((c) => only.contains(c.savedItemId.value)).length;
  }

  /// How many cards are due at [now].
  Future<int> dueCount(DateTime now) async =>
      ((await _l.getDueFlashcards(now)).valueOrNull ?? const []).length;

  /// Rates [cardId] at [now] and records the rating in the review journal.
  /// Returns the card with its new due time. [collectionId] names the
  /// collection being reviewed, for statistics.
  Future<Outcome<FlashcardView>> rate(
    String cardId,
    ReviewGrade grade,
    DateTime now, {
    String? collectionId,
  }) async {
    final id = _id(cardId);
    if (id == null) return const Unavailable('invalid');
    final rating = reviewRatingOf(switch (grade) {
      ReviewGrade.again => FsrsGrade.again,
      ReviewGrade.hard => FsrsGrade.hard,
      ReviewGrade.good => FsrsGrade.good,
      ReviewGrade.easy => FsrsGrade.easy,
    });
    final r = await _l.submitReview(id, rating, now);
    if (r case Failure()) return outcomeOfResult(r, _logger).castTo();
    // The rating is stored. Building the view only reads; a failure there
    // must not look like a failed rating, which the user would repeat.
    final outcome = r.valueOrNull!;
    final card = outcome.flashcard;
    // The SDK stored the rating; the journal follows. Its id is the SDK's
    // review history id, so a repeated append is ignored. A journal that
    // cannot be written loses this one event for statistics only.
    try {
      await _journal.append(
        ReviewEvent(
          id: outcome.reviewHistoryId.value,
          cardId: card.id.value,
          savedItemId: card.savedItemId.value,
          grade: grade.name,
          at: now.toUtc(),
          utcOffsetMinutes: now.toLocal().timeZoneOffset.inMinutes,
          nextDueAt: card.nextReviewTime,
          collectionId: collectionId,
        ),
      );
    } on FileSystemException catch (e) {
      _logger.log(
        LogEvent(
          LogLevel.warning,
          'review_journal_write_failed',
          context: {'error': e.osError?.errorCode ?? 0},
        ),
      );
    }
    try {
      return Ready(await _view(card));
    } catch (_) {
      return Ready(
        FlashcardView(
          id: card.id.value,
          savedItemId: card.savedItemId.value,
          front: card.front,
          back: card.back,
          dueAt: card.nextReviewTime,
        ),
      );
    }
  }

  Future<FlashcardView> _view(Flashcard c) async {
    String? language;
    final item = (await _l.getSavedItem(c.savedItemId)).valueOrNull;
    if (item != null && !item.isOrphaned) {
      language = (await _userData.senseLocation(
        item.wordSenseId.value,
      ))?.language;
    }
    return FlashcardView(
      id: c.id.value,
      savedItemId: c.savedItemId.value,
      front: c.front,
      back: c.back,
      dueAt: c.nextReviewTime,
      language: language,
    );
  }
}

extension on Outcome<Object?> {
  Outcome<T> castTo<T>() => switch (this) {
    Ready() => throw StateError('cast of a ready outcome'),
    Unavailable(:final reason) => Unavailable(reason),
    Failed(:final message) => Failed(message),
  };
}
