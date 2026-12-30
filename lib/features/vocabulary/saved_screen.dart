import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/sdk/views.dart';
import '../../l10n/generated/app_localizations.dart';
import '../common/dialogs.dart';
import 'backup_actions.dart';
import 'user_data_providers.dart';

/// Saved words (with a tag filter) and collections, plus backup actions.
class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.savedTitle),
          actions: [
            PopupMenuButton<String>(
              key: const Key('backup-menu'),
              tooltip: l.backupTitle,
              icon: const Icon(Icons.save_alt),
              onSelected: (v) => switch (v) {
                'export' => exportBackup(context, ref),
                'csv' => exportWordList(context, ref),
                'csv-import' => importWordListFile(context, ref),
                _ => restoreBackup(context, ref),
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  key: const Key('export-backup'),
                  value: 'export',
                  child: Text(l.exportBackup),
                ),
                PopupMenuItem(
                  key: const Key('export-csv'),
                  value: 'csv',
                  child: Text(l.exportWordList),
                ),
                PopupMenuItem(
                  key: const Key('import-csv'),
                  value: 'csv-import',
                  child: Text(l.importWordList),
                ),
                PopupMenuItem(
                  key: const Key('restore-backup'),
                  value: 'restore',
                  child: Text(l.restoreBackup),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(key: const Key('tab-words'), text: l.wordsTab),
              Tab(key: const Key('tab-collections'), text: l.collectionsTab),
            ],
          ),
        ),
        body: const TabBarView(children: [_Words(), _Collections()]),
      ),
    );
  }
}

class _Words extends ConsumerStatefulWidget {
  const _Words();

  @override
  ConsumerState<_Words> createState() => _WordsState();
}

class _WordsState extends ConsumerState<_Words> {
  String? _tag;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final items = ref.watch(savedItemsProvider);
    return items.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Center(child: Text(l.actionFailed)),
      data: (all) {
        if (all.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l.noSavedItems, key: const Key('no-saved')),
          );
        }
        final tags = {for (final i in all) ...i.tags}.toList()..sort();
        final shown = _tag == null
            ? all
            : all.where((i) => i.tags.contains(_tag)).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (tags.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    for (final t in [null, ...tags])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          key: Key('tag-filter-${t ?? 'all'}'),
                          label: Text(t ?? l.allTags),
                          selected: _tag == t,
                          onSelected: (_) => setState(() => _tag = t),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: ListView(
                children: [for (final i in shown) SavedItemTile(item: i)],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A saved word in a list; opens its page.
class SavedItemTile extends StatelessWidget {
  const SavedItemTile({super.key, required this.item});

  final SavedItemView item;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListTile(
      key: Key('saved-${item.headword}'),
      title: Text(item.headword),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.definition, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (item.tags.isNotEmpty)
            Text(item.tags.join(' · '), style: theme.textTheme.labelSmall),
          if (!item.isAvailable)
            Text(
              l.notAvailable,
              key: Key('unavailable-${item.headword}'),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
        ],
      ),
      trailing: item.location == null
          ? null
          : Text(item.location!.language, style: theme.textTheme.labelMedium),
      onTap: () => context.push('/saved/item/${item.id}'),
    );
  }
}

class _Collections extends ConsumerWidget {
  const _Collections();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final collections = ref.watch(collectionsProvider);
    Future<void> create() async {
      final name = await askText(
        context,
        title: l.newCollection,
        action: l.create,
      );
      if (name == null) return;
      final u = await ref.read(userDataProvider.future);
      await u?.createCollection(name);
      ref.invalidate(collectionsProvider);
    }

    return collections.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Center(child: Text(l.actionFailed)),
      data: (list) => ListView(
        children: [
          ListTile(
            key: const Key('new-collection'),
            leading: const Icon(Icons.create_new_folder_outlined),
            title: Text(l.newCollection),
            onTap: create,
          ),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l.noCollections),
            ),
          for (final c in list)
            ListTile(
              key: Key('collection-${c.name}'),
              leading: const Icon(Icons.folder_outlined),
              title: Text(c.name),
              subtitle: Text(l.wordCount(c.itemIds.length)),
              onTap: () => context.push('/saved/collection/${c.id}'),
            ),
        ],
      ),
    );
  }
}
