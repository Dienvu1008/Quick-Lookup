import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/sdk/outcome.dart';
import '../../core/sdk/user_data.dart';
import '../../core/sdk/views.dart';
import '../../l10n/generated/app_localizations.dart';
import '../common/dialogs.dart';
import '../entry/entry_screen.dart';
import '../review/review_providers.dart';
import 'user_data_providers.dart';

/// One saved word: its snapshot, note, tags and collections.
class SavedItemScreen extends ConsumerWidget {
  const SavedItemScreen({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref
        .watch(savedItemsProvider)
        .value
        ?.where((i) => i.id == itemId)
        .firstOrNull;
    if (item == null) return Scaffold(appBar: AppBar());
    return _ItemView(key: ValueKey(item.id), item: item);
  }
}

class _ItemView extends ConsumerStatefulWidget {
  const _ItemView({super.key, required this.item});

  final SavedItemView item;

  @override
  ConsumerState<_ItemView> createState() => _ItemViewState();
}

class _ItemViewState extends ConsumerState<_ItemView> {
  late final _note = TextEditingController(text: widget.item.note ?? '');
  final _tag = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    _tag.dispose();
    super.dispose();
  }

  Future<void> _change(
    Future<Object?> Function(UserData u) action, {
    String? done,
  }) async {
    final u = await ref.read(userDataProvider.future);
    if (u == null) return;
    await action(u);
    ref
      ..invalidate(savedItemsProvider)
      ..invalidate(collectionsProvider);
    if (done != null && mounted) showMessage(context, done);
  }

  Future<void> _addToReview(AppLocalizations l) async {
    final r = await ref.read(reviewsProvider.future);
    if (r == null) return;
    final done = await r.enable(widget.item.id);
    ref
      ..invalidate(hasCardProvider(widget.item.id))
      ..invalidate(dueCountProvider)
      ..invalidate(cardCountProvider);
    if (!mounted) return;
    showMessage(context, done is Ready ? l.reviewItemAdded : l.actionFailed);
  }

  Future<void> _addTag() async {
    final t = _tag.text.trim();
    if (t.isEmpty) return;
    _tag.clear();
    await _change((u) => u.addTag(widget.item.id, t));
  }

  Future<void> _delete(AppLocalizations l) async {
    if (!await confirm(context, text: l.deleteItemConfirm, action: l.delete)) {
      return;
    }
    await _change((u) => u.remove(widget.item.id));
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final item = widget.item;
    final collections = ref.watch(collectionsProvider).value ?? const [];
    final location = item.location;
    return Scaffold(
      appBar: AppBar(
        title: Text(item.headword),
        actions: [
          IconButton(
            key: const Key('delete-item'),
            tooltip: l.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(l),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(item.headword, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          SelectableText(item.definition),
          const SizedBox(height: 8),
          if (location == null)
            Text(
              l.notAvailable,
              key: const Key('item-unavailable'),
              style: TextStyle(color: theme.colorScheme.error),
            )
          else
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: const Key('open-entry'),
                icon: const Icon(Icons.menu_book_outlined),
                label: Text(l.openEntry),
                onPressed: () => context.push(
                  entryPath(location.language, location.headword),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: (ref.watch(hasCardProvider(item.id)).value ?? false)
                ? Chip(
                    key: const Key('in-review-deck'),
                    avatar: const Icon(Icons.school_outlined, size: 18),
                    label: Text(l.reviewInDeck),
                  )
                : OutlinedButton.icon(
                    key: const Key('add-to-review'),
                    icon: const Icon(Icons.school_outlined),
                    label: Text(l.reviewAddItem),
                    onPressed: () => _addToReview(l),
                  ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('note-field'),
            controller: _note,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: l.noteLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const Key('save-note'),
              onPressed: () => _change(
                (u) => u.setNote(item.id, _note.text),
                done: l.noteSaved,
              ),
              child: Text(l.saveNote),
            ),
          ),
          Text(l.tagsTitle, style: theme.textTheme.titleMedium),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final t in item.tags)
                InputChip(
                  key: Key('tag-$t'),
                  label: Text(t),
                  onDeleted: () => _change((u) => u.removeTag(item.id, t)),
                ),
            ],
          ),
          TextField(
            key: const Key('tag-field'),
            controller: _tag,
            decoration: InputDecoration(
              hintText: l.addTag,
              suffixIcon: IconButton(
                key: const Key('add-tag'),
                tooltip: l.addTag,
                icon: const Icon(Icons.add),
                onPressed: _addTag,
              ),
            ),
            onSubmitted: (_) => _addTag(),
          ),
          const SizedBox(height: 16),
          Text(l.collectionsTab, style: theme.textTheme.titleMedium),
          for (final c in collections)
            CheckboxListTile(
              key: Key('member-${c.name}'),
              contentPadding: EdgeInsets.zero,
              title: Text(c.name),
              value: c.itemIds.contains(item.id),
              onChanged: (v) => _change(
                (u) => u.setInCollection(item.id, c.id, member: v ?? false),
              ),
            ),
          if (collections.isEmpty) Text(l.noCollections),
        ],
      ),
    );
  }
}
