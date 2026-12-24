import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// Asks before a destructive action; true when confirmed.
Future<bool> confirm(
  BuildContext context, {
  required String text,
  required String action,
}) async {
  final l = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const Key('confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Asks for a short text such as a collection name; null when cancelled.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String action,
  String initial = '',
}) async {
  final l = AppLocalizations.of(context);
  final controller = TextEditingController(text: initial);
  final text = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        key: const Key('ask-text'),
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(labelText: l.collectionName),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const Key('ask-ok'),
          onPressed: () => Navigator.of(context).pop(controller.text),
          child: Text(action),
        ),
      ],
    ),
  );
  // Not disposed here: the dialog's closing animation still uses it.
  final t = text?.trim();
  return t == null || t.isEmpty ? null : t;
}

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text, key: const Key('message'))));
