import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/user_data.dart';
import '../../core/sdk/views.dart';
import '../review/review_providers.dart';

/// The user data of the opened dictionary, or null while none is open.
final userDataProvider = FutureProvider<UserData?>((ref) async {
  final g = await ref.watch(gatewayProvider.future);
  return switch (g) {
    Ready(:final value) => value.userData,
    _ => null,
  };
});

Future<List<T>> _list<T>(
  Ref ref,
  Future<Outcome<List<T>>> Function(UserData u) read,
) async {
  final u = await ref.watch(userDataProvider.future);
  if (u == null) return const [];
  return switch (await read(u)) {
    Ready(:final value) => value,
    _ => const [],
  };
}

final savedItemsProvider = FutureProvider<List<SavedItemView>>(
  (ref) => _list(ref, (u) => u.savedItems()),
);

final collectionsProvider = FutureProvider<List<CollectionView>>(
  (ref) => _list(ref, (u) => u.collections()),
);

final historyProvider = FutureProvider<List<HistoryEntryView>>(
  (ref) => _list(ref, (u) => u.history()),
);

final historyEnabledProvider = FutureProvider<bool>((ref) async {
  final u = await ref.watch(userDataProvider.future);
  return u != null && await u.historyEnabled();
});

/// Rereads every user-data list and the review counts, after a change, an
/// import or a restore.
void refreshUserData(WidgetRef ref) {
  ref
    ..invalidate(savedItemsProvider)
    ..invalidate(collectionsProvider)
    ..invalidate(historyProvider)
    ..invalidate(historyEnabledProvider)
    // A restore or an import changes the review deck too.
    ..invalidate(dueCountProvider)
    ..invalidate(hasCardProvider)
    ..invalidate(cardCountProvider);
}
