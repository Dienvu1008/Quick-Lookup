import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/app.dart';
import 'package:quicklookup/core/providers.dart';
import 'package:quicklookup/core/sdk/lookup_gateway.dart';
import 'package:quicklookup/core/speech/device_voice.dart';
import 'package:quicklookup/core/storage/app_paths.dart';

import '../support/fakes.dart';
import '../support/sample_packs.dart';

Widget _app(AppPaths paths, {FakeVoiceEngine? engine, FakeClipPlayer? clips}) {
  final e = engine ?? FakeVoiceEngine();
  final c = clips ?? FakeClipPlayer();
  return ProviderScope(
    overrides: [
      appPathsProvider.overrideWith((ref) async => paths),
      speechSetupProvider.overrideWith(
        (ref) async => SpeechSetup(voice: DeviceVoice(e), playClip: c.play),
      ),
    ],
    child: const QuickLookupApp(),
  );
}

/// Pumps while real I/O (the SDK) runs outside the fake clock.
Future<void> pumpUntil(
  WidgetTester tester,
  Finder finder, {
  int tries = 60,
}) async {
  for (var i = 0; i < tries && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
  }
}

Future<void> closeScope(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
}

/// Lets route and sheet animations finish (pumpAndSettle would wait for
/// progress indicators).
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// Types [query] in the search box and waits for its results.
Future<void> search(WidgetTester tester, String query, Finder expected) async {
  await pumpUntil(tester, find.byKey(const Key('search-field')));
  await tester.enterText(find.byKey(const Key('search-field')), query);
  await tester.pump(const Duration(milliseconds: 300)); // Debounce.
  await pumpUntil(tester, expected);
  expect(expected, findsOneWidget);
}

Future<SampleBundle> _bundle(WidgetTester tester, {bool audio = false}) async {
  late SampleBundle bundle;
  await tester.runAsync(
    () async => bundle = await SampleBundle.create(audio: audio),
  );
  addTearDown(bundle.dispose);
  return bundle;
}

AppPaths _paths(SampleBundle b) =>
    AppPaths(packDirectory: b.packs, dataDirectory: b.data);

void main() {
  testWidgets('search, open an entry, and look up a word of an example', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(_app(_paths(bundle)));
    expect(find.text('Preparing the dictionary…'), findsOneWidget);

    await search(tester, 'house', find.byKey(const Key('hit-en-house')));
    await tester.tap(find.byKey(const Key('hit-en-house')));
    // The gloss is also in the search results; wait for the entry itself.
    await pumpUntil(tester, find.byKey(const Key('entry-source')));
    await settle(tester);
    expect(find.text('a building to live in'), findsOneWidget);
    expect(find.byKey(const Key('translations')), findsOneWidget);
    expect(find.textContaining('nhà'), findsWidgets);
    expect(find.byKey(const Key('entry-source')), findsOneWidget);

    // The corpus sentence linked to "house"; tap "look" in it.
    const sentence = 'I look at the house.';
    expect(find.text(sentence), findsOneWidget);
    await tester.tap(find.byKey(const Key('lookup-$sentence')));
    await settle(tester);
    await pumpUntil(tester, find.byKey(const Key('token-look')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('token-look')));
    await pumpUntil(tester, find.byKey(const Key('candidate-look')));
    await tester.tap(find.byKey(const Key('candidate-look')));
    await pumpUntil(tester, find.widgetWithText(AppBar, 'look'));
    await tester.pumpAndSettle();
    await pumpUntil(tester, find.byKey(const Key('entry-source')));
    expect(find.text('to use the eyes'), findsOneWidget);
    await closeScope(tester);
  });

  testWidgets('says when nothing is found', (tester) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(_app(_paths(bundle)));
    await search(tester, 'qqqqzz', find.byKey(const Key('no-results')));
    await closeScope(tester);
  });

  testWidgets('scope chips limit the search to one language', (tester) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(_app(_paths(bundle)));
    await pumpUntil(tester, find.byKey(const Key('scope-vi')));
    await tester.tap(find.byKey(const Key('scope-vi')));
    await search(tester, 'nhà', find.byKey(const Key('hit-vi-nhà')));
    expect(find.byKey(const Key('hit-en-house')), findsNothing);
    await closeScope(tester);
  });

  testWidgets('pronounce plays the recording or explains a missing voice', (
    tester,
  ) async {
    final bundle = await _bundle(tester, audio: true);
    final clips = FakeClipPlayer();
    await tester.pumpWidget(
      _app(
        _paths(bundle),
        engine: FakeVoiceEngine(available: {'en-US'}),
        clips: clips,
      ),
    );
    await search(tester, 'house', find.byKey(const Key('hit-en-house')));
    await tester.tap(find.byKey(const Key('hit-en-house')));
    await pumpUntil(tester, find.byKey(const Key('pronounce')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('pronounce')));
    await pumpUntil(tester, find.byKey(const Key('pronunciation-result')));
    expect(find.text('Played a recording'), findsOneWidget);
    expect(clips.played, hasLength(1));

    // Vietnamese has no recording and no device voice here.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await search(tester, 'nhà', find.byKey(const Key('hit-vi-nhà')));
    await tester.tap(find.byKey(const Key('hit-vi-nhà')));
    await pumpUntil(tester, find.byKey(const Key('pronounce')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('pronounce')));
    await pumpUntil(tester, find.textContaining('No voice for this language'));
    expect(find.textContaining('No voice for this language'), findsOneWidget);
    await closeScope(tester);
  });

  testWidgets('the status screen shows the ready packs', (tester) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(_app(_paths(bundle)));
    await pumpUntil(tester, find.byKey(const Key('search-field')));
    await tester.tap(find.byKey(const Key('open-status')));
    await pumpUntil(tester, find.byKey(const Key('dictionary-ready')));
    expect(find.textContaining('dictionary packs ready'), findsOneWidget);
    await closeScope(tester);
  });

  testWidgets('explains when no dictionary is installed', (tester) async {
    final dir = Directory.systemTemp.createTempSync('ql_empty_');
    addTearDown(() => dir.deleteSync(recursive: true));
    await tester.pumpWidget(
      _app(
        AppPaths(
          packDirectory: Directory('${dir.path}/packs'),
          dataDirectory: Directory('${dir.path}/data'),
        ),
      ),
    );
    await pumpUntil(tester, find.text('No dictionary is installed yet.'));
    expect(find.text('No dictionary is installed yet.'), findsOneWidget);
    await closeScope(tester);
  });
}
