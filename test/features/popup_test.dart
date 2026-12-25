import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/platform/desktop.dart';
import 'package:quicklookup/core/settings/app_settings.dart';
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
  testWidgets('a hotkey lookup shows the entry; Esc dismisses it', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    final desktop = FakeDesktop();
    await tester.pumpWidget(testApp(_paths(bundle), desktop: desktop));
    await pumpUntil(tester, find.byKey(const Key('search-field')));
    expect(desktop.configured, isNotEmpty, reason: 'settings sent at start');

    desktop.lookupsController.add(
      const PopupRequest(seq: 1, text: 'house', source: 'uia'),
    );
    await pumpUntil(tester, find.byKey(const Key('popup-translations')));
    expect(find.byKey(const Key('popup-headword')), findsOneWidget);
    expect(find.text('house'), findsWidgets);
    expect(find.text('nhà'), findsOneWidget);
    expect(find.text('1. a building to live in'), findsOneWidget);
    expect(
      find.byKey(const Key('search-field')),
      findsNothing,
      reason: 'the app screens are offstage behind the popup',
    );
    await io(tester);
    expect(desktop.calls, contains('painted 1'));

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await io(tester);
    expect(desktop.calls, contains('dismiss'));
    expect(find.byKey(const Key('popup-headword')), findsNothing);
    expect(find.byKey(const Key('search-field')), findsOneWidget);
    await closeScope(tester);
  });

  testWidgets('nothing selected, no entry and clipboard notes', (tester) async {
    final bundle = await _bundle(tester);
    final desktop = FakeDesktop();
    await tester.pumpWidget(testApp(_paths(bundle), desktop: desktop));
    await pumpUntil(tester, find.byKey(const Key('search-field')));

    desktop.lookupsController.add(
      const PopupRequest(seq: 1, text: '  ', source: 'none'),
    );
    await pumpUntil(tester, find.byKey(const Key('popup-nothing')));
    expect(find.textContaining('Ctrl+Alt+D'), findsOneWidget);

    desktop.lookupsController.add(
      const PopupRequest(
        seq: 2,
        text: 'qqqqzz',
        source: 'clipboard',
        elevatedTarget: true,
      ),
    );
    await pumpUntil(tester, find.byKey(const Key('popup-no-entry')));
    expect(find.textContaining('administrator'), findsOneWidget);
    await closeScope(tester);
  });

  testWidgets('Open in Quick Lookup shows the full entry in the app', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    final desktop = FakeDesktop();
    await tester.pumpWidget(testApp(_paths(bundle), desktop: desktop));
    await pumpUntil(tester, find.byKey(const Key('search-field')));
    desktop.lookupsController.add(
      const PopupRequest(seq: 1, text: 'look up', source: 'copy'),
    );
    await pumpUntil(tester, find.byKey(const Key('popup-headword')));
    expect(find.text('look up'), findsWidgets);
    await tester.tap(find.byKey(const Key('popup-open')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('entry-source')));
    expect(desktop.calls, contains('openApp'));
    expect(find.text('to search for a word'), findsOneWidget);

    // The lookup is in the history.
    await tester.pageBack();
    await settle(tester);
    await tapWhenThere(tester, find.byKey(const Key('open-history')));
    await pumpUntil(tester, find.byKey(const Key('history-look up')));
    expect(find.byKey(const Key('history-look up')), findsOneWidget);
    await closeScope(tester);
  });

  testWidgets('settings change the hotkey and report a conflict', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    final desktop = FakeDesktop();
    await tester.pumpWidget(testApp(_paths(bundle), desktop: desktop));
    await tapWhenThere(tester, find.byKey(const Key('open-settings')));
    await pumpUntil(tester, find.byKey(const Key('apply-hotkey')));

    await tester.tap(find.byKey(const Key('mod-Shift')));
    await settle(tester);
    desktop.nextStatus = HotkeyStatus.inUse;
    await tester.tap(find.byKey(const Key('apply-hotkey')));
    await io(tester);
    expect(find.textContaining('used by another app'), findsOneWidget);

    await tester.tap(find.byKey(const Key('apply-hotkey')));
    await io(tester);
    expect(
      tester.widget<Text>(find.byKey(const Key('hotkey-message'))).data,
      'Ctrl+Alt+Shift+D is ready.',
    );
    expect(
      desktop.configured.last.hotkey,
      const Hotkey(Hotkey.control | Hotkey.alt | Hotkey.shift, 0x44),
    );

    await tester.tap(find.byKey(const Key('capture-uia')));
    await io(tester);
    expect(desktop.configured.last.capture, CaptureMethod.uia);

    await tester.scrollUntilVisible(
      find.byKey(const Key('start-at-sign-in')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('start-at-sign-in')));
    await io(tester);
    expect(desktop.calls, contains('startup true'));

    // Saved: a restart reads the same settings.
    final file = File('${bundle.data.path}/settings.json');
    String read() {
      try {
        return file.readAsStringSync();
      } on FileSystemException {
        return ''; // Being replaced right now.
      }
    }

    for (var i = 0; i < 30 && !read().contains('uia'); i++) {
      await io(tester);
    }
    expect(read(), contains('uia'));
    await closeScope(tester);
    final again = FakeDesktop();
    await tester.pumpWidget(testApp(_paths(bundle), desktop: again));
    await pumpUntil(tester, find.byKey(const Key('search-field')));
    for (var i = 0; i < 30 && again.configured.isEmpty; i++) {
      await io(tester);
    }
    expect(again.configured.last.capture, CaptureMethod.uia);
    expect(again.configured.last.hotkey.label, 'Ctrl+Alt+Shift+D');
    await closeScope(tester);
  });
}
