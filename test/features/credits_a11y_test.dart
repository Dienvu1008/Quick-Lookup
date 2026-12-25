import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/platform/desktop.dart';
import 'package:quicklookup/core/storage/app_paths.dart';

import '../support/fakes.dart';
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

/// Accessibility guidelines of Flutter's test library (A-15): labelled and
/// large enough tap targets, text contrast.
Future<void> expectAccessible(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void main() {
  testWidgets('A-14: credits list the sources and the CC BY-SA statement', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await tapWhenThere(tester, find.byKey(const Key('open-status')));
    await tapWhenThere(tester, find.byKey(const Key('open-credits')));
    await pumpUntil(tester, find.byKey(const Key('cc-by-sa-statement')));
    expect(find.textContaining('CC BY-SA 4.0'), findsWidgets);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('credit-'),
      ),
      findsWidgets,
      reason: 'the sample packs list their sources',
    );
    await tester.tap(find.byKey(const Key('open-license-texts')));
    await settle(tester);
    await settle(tester);
    expect(find.byType(LicensePage), findsOneWidget);
    await closeScope(tester);
  });

  testWidgets('A-15: main screens meet the accessibility guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final bundle = await _bundle(tester);
    final desktop = FakeDesktop();
    await tester.pumpWidget(testApp(_paths(bundle), desktop: desktop));
    await pumpUntil(tester, find.byKey(const Key('search-field')));
    await settle(tester);
    await expectAccessible(tester);

    await searchFor(tester, 'house', find.byKey(const Key('hit-en-house')));
    await settle(tester);
    await expectAccessible(tester);

    await tester.tap(find.byKey(const Key('hit-en-house')));
    await pumpUntil(tester, find.byKey(const Key('entry-source')));
    await settle(tester);
    await expectAccessible(tester);

    desktop.lookupsController.add(
      const PopupRequest(seq: 1, text: 'house', source: 'uia'),
    );
    await pumpUntil(tester, find.byKey(const Key('popup-translations')));
    await settle(tester);
    await expectAccessible(tester);
    handle.dispose();
    await closeScope(tester);
  });

  testWidgets('large text (200 %) does not overflow the main screens', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await searchFor(tester, 'house', find.byKey(const Key('hit-en-house')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('hit-en-house')));
    await pumpUntil(tester, find.byKey(const Key('pronounce')));
    await settle(tester);
    await tester.pageBack();
    await settle(tester);
    await tapWhenThere(tester, find.byKey(const Key('open-saved')));
    await tester.pageBack();
    await settle(tester);
    await tapWhenThere(tester, find.byKey(const Key('open-history')));
    await tester.pageBack();
    await settle(tester);
    await tapWhenThere(tester, find.byKey(const Key('open-status')));
    // Overflow errors fail the test through the framework's error handler.
    await closeScope(tester);
  });
}
