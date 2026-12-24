import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/app.dart';
import 'package:quicklookup/core/datasets/pack_delivery.dart';
import 'package:quicklookup/core/providers.dart';
import 'package:quicklookup/core/sdk/lookup_gateway.dart';
import 'package:quicklookup/core/speech/device_voice.dart';
import 'package:quicklookup/core/storage/app_paths.dart';

import '../support/fakes.dart';
import '../support/sample_packs.dart';

const _in = DeliveryState(DeliveryStatus.installed);

Widget _app(SampleBundle bundle, FakePackDelivery delivery) => ProviderScope(
  overrides: [
    packDeliveryProvider.overrideWith((ref) async => delivery),
    appPathsProvider.overrideWith(
      (ref) async =>
          AppPaths(packDirectory: bundle.packs, dataDirectory: bundle.data),
    ),
    speechSetupProvider.overrideWith(
      (ref) async => SpeechSetup(voice: DeviceVoice(FakeVoiceEngine())),
    ),
  ],
  child: const QuickLookupApp(),
);

Future<void> pumpUntil(WidgetTester tester, Finder f, {int tries = 60}) async {
  for (var i = 0; i < tries && f.evaluate().isEmpty; i++) {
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
  testWidgets('installing German also requests English', (tester) async {
    late SampleBundle bundle;
    await tester.runAsync(() async => bundle = await SampleBundle.create());
    addTearDown(bundle.dispose);
    final delivery = FakePackDelivery(
      directory: bundle.packs,
      states: {'lang_vi': _in},
    );
    await tester.pumpWidget(_app(bundle, delivery));
    await pumpUntil(tester, find.byKey(const Key('open-languages')));
    await tester.tap(find.byKey(const Key('open-languages')));
    await pumpUntil(tester, find.byKey(const Key('install-de')));
    await tester.tap(find.byKey(const Key('install-de')));
    await tester.pump();
    expect(delivery.installs.single, ['lang_de', 'lang_en']);
    await closeScope(tester);
  });

  testWidgets('English cannot be removed while Chinese is installed', (
    tester,
  ) async {
    late SampleBundle bundle;
    await tester.runAsync(() async => bundle = await SampleBundle.create());
    addTearDown(bundle.dispose);
    final delivery = FakePackDelivery(
      directory: bundle.packs,
      states: {'lang_en': _in, 'lang_zh': _in},
    );
    await tester.pumpWidget(_app(bundle, delivery));
    await pumpUntil(tester, find.byKey(const Key('open-languages')));
    await tester.tap(find.byKey(const Key('open-languages')));
    await pumpUntil(tester, find.byKey(const Key('remove-en')));
    await tester.tap(find.byKey(const Key('remove-en')));
    await tester.pump();
    // The messenger shows the snack bar on every Scaffold of the route stack.
    expect(find.textContaining('English is needed by Chinese'), findsWidgets);
    expect(delivery.removals, isEmpty);
    await closeScope(tester);
  });

  testWidgets('a damaged pack offers Repair, which fetches its asset pack', (
    tester,
  ) async {
    late SampleBundle bundle;
    await tester.runAsync(() async {
      bundle = await SampleBundle.create();
      final catalog =
          jsonDecode(
                File('${bundle.packs.path}/catalog.json').readAsStringSync(),
              )
              as Map;
      final entry = (catalog['packs'] as List)
          .cast<Map<String, Object?>>()
          .firstWhere((e) => (e['packId'] as String).endsWith('-ext'));
      File('${bundle.packs.path}/${entry['file']}').writeAsBytesSync([1, 2, 3]);
    });
    addTearDown(bundle.dispose);
    final delivery = FakePackDelivery(directory: bundle.packs);
    await tester.pumpWidget(_app(bundle, delivery));
    await pumpUntil(tester, find.byKey(const Key('repair')));
    expect(find.byKey(const Key('pack-problems')), findsOneWidget);
    await tester.tap(find.byKey(const Key('repair')));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    expect(delivery.removals, ['lang_en']);
    expect(delivery.installs.single, ['lang_en']);
    await closeScope(tester);
  });

  testWidgets('an installed language reopens the dictionary', (tester) async {
    late SampleBundle bundle;
    await tester.runAsync(() async => bundle = await SampleBundle.create());
    addTearDown(bundle.dispose);
    final delivery = FakePackDelivery(directory: bundle.packs);
    var opened = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packDeliveryProvider.overrideWith((ref) async => delivery),
          appPathsProvider.overrideWith((ref) async {
            opened++;
            return AppPaths(
              packDirectory: bundle.packs,
              dataDirectory: bundle.data,
            );
          }),
          speechSetupProvider.overrideWith(
            (ref) async => SpeechSetup(voice: DeviceVoice(FakeVoiceEngine())),
          ),
        ],
        child: const QuickLookupApp(),
      ),
    );
    await pumpUntil(tester, find.byKey(const Key('dictionary-ready')));
    expect(opened, 1);
    delivery.emit('lang_vi', _in);
    await pumpUntil(
      tester,
      find.byKey(const Key('preparing-never')),
      tries: 10,
    );
    expect(opened, 2);
    await closeScope(tester);
  });

  testWidgets('a failing download is explained, not thrown', (tester) async {
    late SampleBundle bundle;
    await tester.runAsync(() async => bundle = await SampleBundle.create());
    addTearDown(bundle.dispose);
    final delivery = FakePackDelivery(directory: bundle.packs)
      ..failInstall = true;
    await tester.pumpWidget(_app(bundle, delivery));
    await pumpUntil(tester, find.byKey(const Key('open-languages')));
    await tester.tap(find.byKey(const Key('open-languages')));
    await pumpUntil(tester, find.byKey(const Key('install-zh')));
    await tester.tap(find.byKey(const Key('install-zh')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('The download could not start'), findsWidgets);
    await closeScope(tester);
  });
}
