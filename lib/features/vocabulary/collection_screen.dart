import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/dialogs.dart';
import 'saved_screen.dart';
import 'user_data_providers.dart';

/// The words of one collection, with rename and delete.
class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({super.key, required this.collectionId});

  final String collectionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final collection = ref
        .watch(collectionsProvider)
        .value
        ?.where((c) => c.id == collectionId)
        .firstOrNull;
    final items = ref.watch(savedItemsProvider).value ?? const [];
    if (collection == null) {
      return Scaffold(appBar: AppBar());
    }
    final inside = [
      for (final i in items)
        if (collection.itemIds.contains(i.id)) i,
    ];
    Future<void> rename() async {
      final name = await askText(
        context,
        title: l.rename,
        action: l.rename,
        initial: collection.name,
      );
      if (name == null) return;
      final u = await ref.read(userDataProvider.future);
      await u?.renameCollection(collection.id, name);
      ref.invalidate(collectionsProvider);
    }

    Future<void> delete() async {
      if (!await confirm(
        context,
        text: l.deleteCollectionConfirm(collection.name),
        action: l.delete,
      )) {
        return;
      }
      final u = await ref.read(userDataProvider.future);
      await u?.deleteCollection(collection.id);
      ref.invalidate(collectionsProvider);
      if (context.mounted) context.pop();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(collection.name),
        actions: [
          IconButton(
            key: const Key('review-collection'),
            tooltip: l.reviewTitle,
            icon: const Icon(Icons.school_outlined),
            onPressed: inside.isEmpty
                ? null
                : () => context.push(
                    '/review?collection=${Uri.encodeQueryComponent(collection.id)}',
                  ),
          ),
          IconButton(
            key: const Key('rename-collection'),
            tooltip: l.rename,
            icon: const Icon(Icons.edit_outlined),
            onPressed: rename,
          ),
          IconButton(
            key: const Key('delete-collection'),
            tooltip: l.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: delete,
          ),
        ],
      ),
      body: inside.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l.emptyCollection),
            )
          : ListView(
              children: [for (final i in inside) SavedItemTile(item: i)],
            ),
    );
  }
}
