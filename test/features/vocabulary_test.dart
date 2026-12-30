import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/testing.dart' show Sample;
import 'package:quicklookup/core/storage/app_paths.dart';

import '../support/sample_packs.dart';
import '../support/widget_helpers.dart';

Future<SampleBundle> _bundle(WidgetTester tester) async {
  late SampleBundle bundle;
  await tester.runAsync(() async => bundle = await SampleBundle.create());
  addTearDown(bundle.dispose);
  return bundle;
}

AppPaths _paths(SampleBundle b) =>
    AppPaths(packDirectory: b.packs, dataDirectory: b.data);

/// Searches "house", opens it and saves its sense.
Future<void> _saveHouse(WidgetTester tester) async {
  await searchFor(tester, 'house', find.byKey(const Key('hit-en-house')));
  await tester.tap(find.byKey(const Key('hit-en-house')));
  await tapWhenThere(
    tester,
    find.byKey(const Key('save-${Sample.houseSense}')),
  );
  await pumpUntil(tester, find.text('Saved'));
  expect(find.text('Saved'), findsOneWidget);
  await tester.pageBack();
  await settle(tester);
}

void main() {
  testWidgets('save a meaning, tag it, note it and file it in a collection', (
    tester,
  ) async {
    // Tall enough that the "Note saved" message does not cover the
    // collection switches at the bottom of the item page.
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await _saveHouse(tester);

    await tapWhenThere(tester, find.byKey(const Key('open-saved')));
    await pumpUntil(tester, find.byKey(const Key('saved-house')));
    expect(find.text('a building to live in'), findsOneWidget);

    // A collection first.
    await tapWhenThere(tester, find.byKey(const Key('tab-collections')));
    await tapWhenThere(tester, find.byKey(const Key('new-collection')));
    await tester.enterText(find.byKey(const Key('ask-text')), 'Trip');
    await tester.tap(find.byKey(const Key('ask-ok')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('collection-Trip')));
    expect(find.text('no words'), findsOneWidget);

    // The item page.
    await tapWhenThere(tester, find.byKey(const Key('tab-words')));
    await tapWhenThere(tester, find.byKey(const Key('saved-house')));
    await pumpUntil(tester, find.byKey(const Key('tag-field')));
    await tester.enterText(find.byKey(const Key('tag-field')), 'home');
    await tester.tap(find.byKey(const Key('add-tag')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('tag-home')));
    expect(find.byKey(const Key('tag-home')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('note-field')), 'to revise');
    await tester.tap(find.byKey(const Key('save-note')));
    await io(tester);
    await pumpUntil(tester, find.text('Note saved'));

    await tester.tap(find.byKey(const Key('member-Trip')));
    await io(tester);
    await tester.pageBack();
    await settle(tester);
    await tapWhenThere(tester, find.byKey(const Key('tab-collections')));
    await pumpUntil(tester, find.text('1 word'));
    expect(find.text('1 word'), findsOneWidget);
    await closeScope(tester);
  });

  testWidgets('the word list exports as a CSV file', (tester) async {
    final bundle = await _bundle(tester);
    final files = MemoryBackupFiles();
    await tester.pumpWidget(testApp(_paths(bundle), backup: files));
    await _saveHouse(tester);
    await tapWhenThere(tester, find.byKey(const Key('open-saved')));
    await pumpUntil(tester, find.byKey(const Key('saved-house')));

    await tapWhenThere(tester, find.byKey(const Key('backup-menu')));
    await tapWhenThere(tester, find.byKey(const Key('export-csv')));
    await pumpUntil(tester, find.byKey(const Key('message')));
    await io(tester);
    expect(find.text('Exported 1 word.'), findsOneWidget);
    expect(files.savedName, startsWith('quicklookup-words-'));
    expect(files.savedName, endsWith('.csv'));
    final text = utf8.decode(files.stored!.skip(3).toList());
    expect(text, startsWith('headword,definition,language,'));
    expect(text, contains('house,a building to live in,en,'));
    await closeScope(tester);
  });

  testWidgets('data survives a restart; a backup restores what was exported', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    final files = MemoryBackupFiles();
    await tester.pumpWidget(testApp(_paths(bundle), backup: files));
    await _saveHouse(tester);

    // Restart: a new app on the same data directory.
    await closeScope(tester);
    await tester.pumpWidget(testApp(_paths(bundle), backup: files));
    await tapWhenThere(tester, find.byKey(const Key('open-saved')));
    await pumpUntil(tester, find.byKey(const Key('saved-house')));
    expect(find.byKey(const Key('saved-house')), findsOneWidget);

    // Export.
    await tapWhenThere(tester, find.byKey(const Key('backup-menu')));
    await tapWhenThere(tester, find.byKey(const Key('export-backup')));
    await pumpUntil(tester, find.byKey(const Key('message')));
    await io(tester);
    expect(
      find.textContaining('Backup saved: 1 word, 0 collections.'),
      findsOneWidget,
    );
    expect(files.savedName, startsWith('quicklookup-backup-'));

    // Delete the word, then restore.
    await tapWhenThere(tester, find.byKey(const Key('saved-house')));
    await tapWhenThere(tester, find.byKey(const Key('delete-item')));
    await tester.tap(find.byKey(const Key('confirm')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('no-saved')));
    expect(find.byKey(const Key('no-saved')), findsOneWidget);

    await tapWhenThere(tester, find.byKey(const Key('backup-menu')));
    await tapWhenThere(tester, find.byKey(const Key('restore-backup')));
    await tester.tap(find.byKey(const Key('confirm')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('saved-house')));
    expect(find.byKey(const Key('saved-house')), findsOneWidget);
    await pumpUntil(tester, find.textContaining('Backup restored'));
    expect(
      find.text('Backup restored: 1 word, 0 collections.'),
      findsOneWidget,
    );
    await closeScope(tester);
  });

  testWidgets('history lists lookups, can be switched off and cleared', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await searchFor(tester, 'house', find.byKey(const Key('hit-en-house')));
    await tester.tap(find.byKey(const Key('hit-en-house')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('pronounce')));
    await tester.pageBack();
    await settle(tester);

    await tapWhenThere(tester, find.byKey(const Key('open-history')));
    await pumpUntil(tester, find.byKey(const Key('history-house')));
    expect(find.byKey(const Key('history-house')), findsOneWidget);

    await tester.tap(find.byKey(const Key('history-switch')));
    await io(tester);
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('history-switch')))
          .value,
      isFalse,
    );

    await tester.tap(find.byKey(const Key('clear-history')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('confirm')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('no-history')));
    expect(find.byKey(const Key('no-history')), findsOneWidget);
    await closeScope(tester);
  });
}
