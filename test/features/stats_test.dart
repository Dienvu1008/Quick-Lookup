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

void main() {
  testWidgets('a review shows up in today, the streak and the goal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));

    // Before any review: an explained empty state.
    await tapWhenThere(tester, find.byKey(const Key('open-review')));
    await tapWhenThere(tester, find.byKey(const Key('open-stats')));
    await pumpUntil(tester, find.byKey(const Key('stats-empty')));
    expect(find.text('0 of 20 cards'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
    await tester.pageBack();
    await settle(tester);

    // Save, add to review, rate once.
    await searchFor(tester, 'house', find.byKey(const Key('hit-en-house')));
    await tester.tap(find.byKey(const Key('hit-en-house')));
    await tapWhenThere(
      tester,
      find.byKey(const Key('save-${Sample.houseSense}')),
    );
    await pumpUntil(tester, find.text('Saved'));
    await tester.pageBack();
    await settle(tester);
    await tapWhenThere(tester, find.byKey(const Key('open-review')));
    await tapWhenThere(tester, find.byKey(const Key('review-add-all')));
    await io(tester);
    await tapWhenThere(tester, find.byKey(const Key('review-reveal')));
    await tester.tap(find.byKey(const Key('review-good')));
    await io(tester);

    await tapWhenThere(tester, find.byKey(const Key('open-stats')));
    await pumpUntil(tester, find.text('1 of 20 cards'));
    expect(find.text('1 of 20 cards'), findsOneWidget);
    expect(find.byKey(const Key('stats-empty')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('stats-streak')),
        matching: find.text('1 day'),
      ),
      findsOneWidget,
    );

    // A goal of 1 is reached at once.
    await tester.tap(find.byKey(const Key('stats-edit-goal')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('ask-text')), '1');
    await tester.tap(find.byKey(const Key('ask-ok')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('stats-goal-met')));
    expect(find.text('1 of 1 cards'), findsOneWidget);

    // A goal out of range is refused.
    await tester.tap(find.byKey(const Key('stats-edit-goal')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('ask-text')), '0');
    await tester.tap(find.byKey(const Key('ask-ok')));
    await io(tester);
    expect(find.text('Enter a number from 1 to 500.'), findsOneWidget);

    await closeScope(tester);
  });
}
