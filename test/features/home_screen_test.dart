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

void main() {
  testWidgets('shows the number of ready packs from the real SDK', (
    tester,
  ) async {
    late SampleBundle bundle;
    await tester.runAsync(() async => bundle = await SampleBundle.create());
    addTearDown(bundle.dispose);

    await tester.pumpWidget(
      _app(AppPaths(packDirectory: bundle.packs, dataDirectory: bundle.data)),
    );
    expect(find.text('Preparing the dictionary…'), findsOneWidget);
    await pumpUntil(tester, find.byKey(const Key('dictionary-ready')));
    expect(find.byKey(const Key('dictionary-ready')), findsOneWidget);
    expect(find.textContaining('dictionary packs ready'), findsOneWidget);
    await closeScope(tester);
  });

  testWidgets('pronunciation plays the recording or explains a missing voice', (
    tester,
  ) async {
    late SampleBundle bundle;
    await tester.runAsync(
      () async => bundle = await SampleBundle.create(audio: true),
    );
    addTearDown(bundle.dispose);
    final clips = FakeClipPlayer();

    await tester.pumpWidget(
      _app(
        AppPaths(packDirectory: bundle.packs, dataDirectory: bundle.data),
        engine: FakeVoiceEngine(available: {'en-US'}),
        clips: clips,
      ),
    );
    await pumpUntil(tester, find.byKey(const Key('say-en')));

    await tester.tap(find.byKey(const Key('say-en')));
    await pumpUntil(tester, find.byKey(const Key('pronunciation-result')));
    expect(find.text('Played a recording'), findsOneWidget);
    expect(clips.played, hasLength(1));

    await tester.tap(find.byKey(const Key('say-vi')));
    await pumpUntil(tester, find.textContaining('No voice for this language'));
    expect(find.textContaining('No voice for this language'), findsOneWidget);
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
