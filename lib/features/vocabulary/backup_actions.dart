import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/user_data.dart';
import '../../core/sdk/views.dart';
import '../../l10n/generated/app_localizations.dart';
import '../common/dialogs.dart';
import 'user_data_providers.dart';
import 'vocabulary_csv.dart';

/// Backup file name with the date, e.g. `quicklookup-backup-2026-12-24.db`.
String backupFileName(DateTime now) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'quicklookup-backup-${now.year}-${two(now.month)}-${two(now.day)}.db';
}

Future<(int, int)> _counts(UserData u) async => (
  switch (await u.savedItems()) {
    Ready(:final value) => value.length,
    _ => 0,
  },
  switch (await u.collections()) {
    Ready(:final value) => value.length,
    _ => 0,
  },
);

/// Exports the User Database through the save dialog and reports the
/// counts it holds (acceptance A-07 compares them after a restore).
Future<void> exportBackup(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final u = await ref.read(userDataProvider.future);
  if (u == null || !context.mounted) return;
  final exported = await u.exportBackup();
  if (exported is! Ready<Uint8List>) {
    if (context.mounted) showMessage(context, l.actionFailed);
    return;
  }
  final saved = await ref
      .read(backupFilesProvider)
      .save(backupFileName(DateTime.now()), exported.value);
  if (!saved || !context.mounted) return;
  final (words, collections) = await _counts(u);
  if (context.mounted) {
    showMessage(context, l.exported(l.wordCount(words), collections));
  }
}

/// Replaces all user data with a chosen backup, after confirmation.
Future<void> restoreBackup(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final u = await ref.read(userDataProvider.future);
  if (u == null || !context.mounted) return;
  if (!await confirm(context, text: l.restoreConfirm, action: l.restore)) {
    return;
  }
  final data = await ref.read(backupFilesProvider).open();
  if (data == null || !context.mounted) return;
  final r = await u.restoreBackup(data);
  if (!context.mounted) return;
  switch (r) {
    case Ready():
      refreshUserData(ref);
      final (words, collections) = await _counts(u);
      if (context.mounted) {
        showMessage(context, l.restored(l.wordCount(words), collections));
      }
    case Unavailable(reason: 'bad-backup'):
      showMessage(context, l.badBackup);
    case _:
      showMessage(context, l.actionFailed);
  }
}

/// Exports the saved words as a CSV file (for a spreadsheet or another
/// flashcard app). Nothing is changed in the User Database.
Future<void> exportWordList(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final u = await ref.read(userDataProvider.future);
  if (u == null || !context.mounted) return;
  final items = await u.savedItems();
  final collections = await u.collections();
  if (items is! Ready<List<SavedItemView>> ||
      collections is! Ready<List<CollectionView>>) {
    if (context.mounted) showMessage(context, l.actionFailed);
    return;
  }
  if (items.value.isEmpty) {
    if (context.mounted) showMessage(context, l.wordListEmpty);
    return;
  }
  final saved = await ref
      .read(backupFilesProvider)
      .save(
        vocabularyCsvFileName(DateTime.now()),
        vocabularyCsv(items.value, collections.value),
      );
  if (saved && context.mounted) {
    showMessage(context, l.wordListExported(l.wordCount(items.value.length)));
  }
}

/// Adds the words of a CSV word list (see [importWordList]). Nothing that
/// is saved is removed.
Future<void> importWordListFile(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final u = await ref.read(userDataProvider.future);
  if (u == null || !context.mounted) return;
  final data = await ref.read(backupFilesProvider).open();
  if (data == null || !context.mounted) return;
  final r = await importWordList(u, data);
  if (!context.mounted) return;
  switch (r) {
    case Ready(:final value):
      refreshUserData(ref);
      final summary = l.wordListImported(
        value.added,
        value.updated,
        value.skipped,
      );
      showMessage(
        context,
        value.incomplete == 0
            ? summary
            : '$summary ${l.wordListIncomplete(value.incomplete)}',
      );
    case Unavailable(reason: 'not-a-word-list'):
      showMessage(context, l.notAWordList);
    case _:
      showMessage(context, l.actionFailed);
  }
}
