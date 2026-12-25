import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/platform/intake.dart';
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

void main() {
  group('IntakeRequest.from (untrusted input)', () {
    test('collapses whitespace, cuts long text, drops odd values', () {
      final r = IntakeRequest.from({
        'origin': 'selection',
        'text': '  give\n\t up  ',
        'lang': 'de',
      });
      expect(r.text, 'give up');
      expect(r.origin, 'selection');
      expect(r.lang, 'de');

      final long = IntakeRequest.from({
        'origin': 'evil',
        'text': 'a' * 5000,
        'lang': 'x' * 100,
      });
      expect(long.text.length, IntakeRequest.maxChars);
      expect(long.origin, 'share');
      expect(long.lang, isNull);

      final empty = IntakeRequest.from({'text': 42});
      expect(empty.text, '');
    });
  });

  testWidgets('the app started from the selection menu shows the entry; '
      'Back returns to the other app', (tester) async {
    final bundle = await _bundle(tester);
    final intake = FakeIntake(
      first: const IntakeRequest(origin: 'selection', text: 'house'),
    );
    await tester.pumpWidget(testApp(_paths(bundle), intake: intake));
    await pumpUntil(tester, find.byKey(const Key('entry-source')));
    expect(find.text('a building to live in'), findsOneWidget);

    await tester.pageBack();
    await settle(tester);
    expect(intake.toCallerCalls, 1);
    expect(find.byKey(const Key('search-field')), findsOneWidget);

    // Recorded in the history with its origin.
    await tapWhenThere(tester, find.byKey(const Key('open-history')));
    await pumpUntil(tester, find.byKey(const Key('history-house')));
    expect(find.byKey(const Key('history-house')), findsOneWidget);
    await closeScope(tester);
  });

  testWidgets('a second request replaces the lookup screen; a link with an '
      'unknown language still finds the word', (tester) async {
    final bundle = await _bundle(tester);
    final intake = FakeIntake();
    await tester.pumpWidget(testApp(_paths(bundle), intake: intake));
    await pumpUntil(tester, find.byKey(const Key('search-field')));

    intake.controller.add(
      const IntakeRequest(origin: 'share', text: 'look up'),
    );
    await pumpUntil(tester, find.text('to search for a word'));
    await settle(tester);

    intake.controller.add(
      const IntakeRequest(origin: 'link', text: 'nhà', lang: 'bad_tag!'),
    );
    await pumpUntil(tester, find.text('nơi để ở'));
    expect(find.text('nơi để ở'), findsOneWidget);

    // One Back leaves for the other app: the first lookup was replaced.
    await tester.pageBack();
    await settle(tester);
    expect(find.byKey(const Key('search-field')), findsOneWidget);
    expect(intake.toCallerCalls, 1);
    await closeScope(tester);
  });

  testWidgets('nothing to look up and no entry are explained', (tester) async {
    final bundle = await _bundle(tester);
    final intake = FakeIntake();
    await tester.pumpWidget(testApp(_paths(bundle), intake: intake));
    await pumpUntil(tester, find.byKey(const Key('search-field')));
    intake.controller.add(const IntakeRequest(origin: 'clipboard', text: ''));
    await pumpUntil(tester, find.text('Nothing to look up.'));
    expect(find.text('Nothing to look up.'), findsOneWidget);
    intake.controller.add(const IntakeRequest(origin: 'share', text: 'qqqzz'));
    await pumpUntil(tester, find.textContaining('No entry for'));
    expect(find.textContaining('No entry for'), findsOneWidget);
    await closeScope(tester);
  });
}
