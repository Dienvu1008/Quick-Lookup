import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/app.dart';
import 'package:quicklookup/core/providers.dart';
import 'package:quicklookup/core/storage/app_paths.dart';

import '../support/sample_packs.dart';

Widget _app(AppPaths paths) => ProviderScope(
  overrides: [appPathsProvider.overrideWith((ref) async => paths)],
  child: const QuickLookupApp(),
);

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

    // The SDK does real file I/O; let it finish outside the fake clock.
    for (
      var i = 0;
      i < 50 && find.byKey(const Key('dictionary-ready')).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    expect(find.byKey(const Key('dictionary-ready')), findsOneWidget);
    expect(find.textContaining('dictionary packs ready'), findsOneWidget);
    expect(find.textContaining('en'), findsWidgets);

    // Dispose the scope so the SDK closes its databases before tearDown.
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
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
    for (
      var i = 0;
      i < 20 && find.text('No dictionary is installed yet.').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(find.text('No dictionary is installed yet.'), findsOneWidget);
  });
}
