import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/reviews.dart';
import '../vocabulary/user_data_providers.dart';

/// The reviews of the opened dictionary, or null while none is open.
final reviewsProvider = FutureProvider<Reviews?>((ref) async {
  final g = await ref.watch(gatewayProvider.future);
  return switch (g) {
    Ready(:final value) => value.reviews,
    _ => null,
  };
});

/// Cards due now. Invalidate after a review or after cards are added.
final dueCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final r = await ref.watch(reviewsProvider.future);
  return r == null ? 0 : r.dueCount(DateTime.now());
});

/// Whether a saved item already has a flashcard.
final hasCardProvider = FutureProvider.autoDispose.family<bool, String>((
  ref,
  itemId,
) async {
  final r = await ref.watch(reviewsProvider.future);
  return r != null && await r.hasCard(itemId);
});

/// How many cards exist, due or not: all of them, or those of the
/// collection [collectionId].
final cardCountProvider = FutureProvider.autoDispose.family<int, String?>((
  ref,
  collectionId,
) async {
  final r = await ref.watch(reviewsProvider.future);
  if (r == null) return 0;
  if (collectionId == null) return r.cardCount();
  final collections = await ref.watch(collectionsProvider.future);
  final c = collections.where((c) => c.id == collectionId).firstOrNull;
  return c == null ? 0 : r.cardCount(only: c.itemIds);
});
