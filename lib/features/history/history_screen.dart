import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/sdk/views.dart';
import '../../l10n/generated/app_localizations.dart';
import '../common/dialogs.dart';
import '../entry/entry_screen.dart';
import '../vocabulary/user_data_providers.dart';

/// Lookup history with the recording switch, delete and clear.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final enabled = ref.watch(historyEnabledProvider).value ?? false;
    final entries = ref.watch(historyProvider).value ?? const [];
    Future<void> clear() async {
      if (!await confirm(
        context,
        text: l.clearHistoryConfirm,
        action: l.clearHistory,
      )) {
        return;
      }
      final u = await ref.read(userDataProvider.future);
      await u?.clearHistory();
      ref.invalidate(historyProvider);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.historyTitle),
        actions: [
          IconButton(
            key: const Key('clear-history'),
            tooltip: l.clearHistory,
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: entries.isEmpty ? null : clear,
          ),
        ],
      ),
      body: ListView(
        children: [
          SwitchListTile(
            key: const Key('history-switch'),
            title: Text(l.historyOn),
            subtitle: Text(l.historyOnHint),
            value: enabled,
            onChanged: (on) async {
              final u = await ref.read(userDataProvider.future);
              await u?.setHistoryEnabled(on);
              ref.invalidate(historyEnabledProvider);
            },
          ),
          const Divider(),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l.noHistory, key: const Key('no-history')),
            ),
          for (final e in entries) _EntryTile(entry: e),
        ],
      ),
    );
  }
}

class _EntryTile extends ConsumerWidget {
  const _EntryTile({required this.entry});

  final HistoryEntryView entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final local = entry.at.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    final when =
        '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
    return ListTile(
      key: Key('history-${entry.query}'),
      title: Text(entry.query),
      subtitle: Text(
        entry.sentence == entry.query ? when : '${entry.sentence}\n$when',
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: IconButton(
        tooltip: l.delete,
        icon: const Icon(Icons.close),
        onPressed: () async {
          final u = await ref.read(userDataProvider.future);
          await u?.deleteHistoryEntry(entry.id);
          ref.invalidate(historyProvider);
        },
      ),
      onTap: () async {
        final u = await ref.read(userDataProvider.future);
        final loc = await u?.senseLocation(entry.senseId);
        if (!context.mounted) return;
        if (loc == null) {
          showMessage(context, l.entryNotFound);
        } else {
          unawaited(context.push(entryPath(loc.language, loc.headword)));
        }
      },
    );
  }
}
