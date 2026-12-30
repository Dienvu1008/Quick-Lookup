import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

/// Searches "house", opens it and saves its sense; ends on the home screen.
Future<void> _saveHouse(WidgetTester tester) async {
  await searchFor(tester, 'house', find.byKey(const Key('hit-en-house')));
  await tester.tap(find.byKey(const Key('hit-en-house')));
  await tapWhenThere(
    tester,
    find.byKey(const Key('save-${Sample.houseSense}')),
  );
  await pumpUntil(tester, find.text('Saved'));
  await tester.pageBack();
  await settle(tester);
}

void main() {
  testWidgets('add a saved word to review, then review it', (tester) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await _saveHouse(tester);

    // The saved word's page offers the review deck.
    await tapWhenThere(tester, find.byKey(const Key('open-saved')));
    await tapWhenThere(tester, find.byKey(const Key('saved-house')));
    await tapWhenThere(tester, find.byKey(const Key('add-to-review')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('in-review-deck')));
    expect(find.byKey(const Key('in-review-deck')), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
    await tester.pageBack();
    await settle(tester);

    // The home screen shows one card due.
    await pumpUntil(tester, find.text('1'));
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('1')),
      findsOneWidget,
    );

    await tapWhenThere(tester, find.byKey(const Key('open-review')));
    await pumpUntil(tester, find.byKey(const Key('review-front')));
    expect(find.text('house'), findsOneWidget);
    expect(find.byKey(const Key('review-back')), findsNothing);

    await tester.tap(find.byKey(const Key('review-reveal')));
    await settle(tester);
    expect(find.text('a building to live in'), findsOneWidget);
    await tester.tap(find.byKey(const Key('review-good')));
    await io(tester);

    // FSRS puts a new card a few minutes ahead, so the session waits.
    await pumpUntil(tester, find.byKey(const Key('review-waiting')));
    expect(find.byKey(const Key('review-waiting')), findsOneWidget);
    await tester.tap(find.byKey(const Key('review-finish')));
    await settle(tester);
    expect(find.text('Session complete'), findsOneWidget);
    expect(find.text('You reviewed 1 card.'), findsOneWidget);

    await closeScope(tester);
  });

  testWidgets('with saved words but no cards, one tap adds them all', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await _saveHouse(tester);

    await tapWhenThere(tester, find.byKey(const Key('open-review')));
    await pumpUntil(tester, find.byKey(const Key('review-add-all')));
    expect(find.text('No cards are due. Come back later.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('review-add-all')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('review-front')));
    expect(find.text('Added 1 word to your review deck.'), findsOneWidget);
    expect(find.byKey(const Key('review-front')), findsOneWidget);

    await closeScope(tester);
  });

  testWidgets('Space shows the answer and 3 rates it Good', (tester) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await _saveHouse(tester);
    await tapWhenThere(tester, find.byKey(const Key('open-review')));
    await tapWhenThere(tester, find.byKey(const Key('review-add-all')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('review-front')));

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await settle(tester);
    expect(find.byKey(const Key('review-back')), findsOneWidget);
    expect(find.byKey(const Key('review-keys')), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('review-waiting')));
    expect(find.text('1 reviewed, 1 left'), findsOneWidget);

    await closeScope(tester);
  });

  testWidgets('keys keep working after the buttons are clicked', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await _saveHouse(tester);
    await tapWhenThere(tester, find.byKey(const Key('open-review')));
    await tapWhenThere(tester, find.byKey(const Key('review-add-all')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('review-reveal')));
    // A click moves the focus to the button, which then disappears.
    await tester.tap(find.byKey(const Key('review-reveal')));
    await settle(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('review-waiting')));
    expect(find.text('1 reviewed, 1 left'), findsOneWidget);
    await closeScope(tester);
  });

  testWidgets('cards that are not due: no offer to add the words again', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await _saveHouse(tester);
    await tapWhenThere(tester, find.byKey(const Key('open-review')));
    await tapWhenThere(tester, find.byKey(const Key('review-add-all')));
    await io(tester);
    await tapWhenThere(tester, find.byKey(const Key('review-reveal')));
    // Easy puts a new card days ahead, so the session ends at once.
    await tester.tap(find.byKey(const Key('review-easy')));
    await io(tester);
    await pumpUntil(tester, find.text('Session complete'));
    expect(find.text('Session complete'), findsOneWidget);
    // Back on the home screen and in again: the card exists but is not due.
    await tester.pageBack();
    await settle(tester);
    await tapWhenThere(tester, find.byKey(const Key('open-review')));
    await pumpUntil(tester, find.byKey(const Key('review-done-title')));
    await io(tester);
    expect(find.text('No cards are due. Come back later.'), findsOneWidget);
    expect(find.byKey(const Key('review-add-all')), findsNothing);
    await closeScope(tester);
  });

  testWidgets('no saved words: the empty state offers the way back', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await tapWhenThere(tester, find.byKey(const Key('open-review')));
    await pumpUntil(tester, find.byKey(const Key('review-done-title')));
    expect(find.text('No cards are due. Come back later.'), findsOneWidget);
    expect(find.byKey(const Key('review-add-all')), findsNothing);
    await tester.tap(find.byKey(const Key('review-back-to-search')));
    await settle(tester);
    expect(find.byKey(const Key('search-field')), findsOneWidget);

    await closeScope(tester);
  });
}
