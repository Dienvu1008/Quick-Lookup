import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

void main() {
  testWidgets('read a text and tap a word to see it in its sentence', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await tapWhenThere(tester, find.byKey(const Key('open-reading')));
    await pumpUntil(tester, find.byKey(const Key('reading-input')));

    await tester.enterText(
      find.byKey(const Key('reading-input')),
      'We have a small house. Birds look at the river.',
    );
    await settle(tester);
    // The language is guessed from the text.
    final english = tester.widget<ChoiceChip>(
      find.byKey(const Key('reading-lang-en')),
    );
    expect(english.selected, isTrue);

    await tester.tap(find.byKey(const Key('reading-start')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-text')));
    expect(find.byKey(const Key('reading-text')), findsOneWidget);

    await tester.tapOnText(find.textRange.ofSubstring('house'));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-candidate-house')));
    expect(find.text('a building to live in'), findsOneWidget);
    // The Vietnamese translation follows once the entry is read.
    await pumpUntil(tester, find.byKey(const Key('reading-vi-house')));
    expect(find.byKey(const Key('reading-vi-house')), findsOneWidget);
    expect(find.textContaining('nhà'), findsOneWidget);

    // A word of the second sentence, looked up in that sentence.
    await tester.tapOnText(find.textRange.ofSubstring('look at'));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-candidate-look')));
    expect(find.text('to use the eyes'), findsOneWidget);

    // Opening a candidate shows its entry.
    await tester.tapOnText(find.textRange.ofSubstring('house'));
    await io(tester);
    await tapWhenThere(
      tester,
      find.byKey(const Key('reading-candidate-house')),
    );
    await pumpUntil(tester, find.text('a building to live in'));
    expect(find.byKey(const Key('reading-text')), findsNothing);

    await closeScope(tester);
  });

  testWidgets('a word without an entry says so; edit returns to the text', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await tapWhenThere(tester, find.byKey(const Key('open-reading')));
    await pumpUntil(tester, find.byKey(const Key('reading-input')));
    await tester.enterText(
      find.byKey(const Key('reading-input')),
      'Zorblax is not a word.',
    );
    await tester.tap(find.byKey(const Key('reading-lang-en')));
    await tester.tap(find.byKey(const Key('reading-start')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-text')));

    await tester.tapOnText(find.textRange.ofSubstring('Zorblax'));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-no-entry')));
    expect(find.byKey(const Key('reading-no-entry')), findsOneWidget);

    await tester.tap(find.byKey(const Key('reading-edit')));
    await settle(tester);
    expect(find.text('Zorblax is not a word.'), findsOneWidget);

    await closeScope(tester);
  });
}
