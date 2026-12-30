import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/app.dart';
import 'package:quicklookup/core/platform/desktop.dart';
import 'package:quicklookup/core/platform/intake.dart';
import 'package:quicklookup/core/platform/ocr.dart';
import 'package:quicklookup/core/providers.dart';
import 'package:quicklookup/core/sdk/lookup_gateway.dart';
import 'package:quicklookup/core/speech/device_voice.dart';
import 'package:quicklookup/core/storage/app_paths.dart';
import 'package:quicklookup/core/storage/backup_files.dart';
import 'package:quicklookup/core/storage/image_files.dart';

import 'fakes.dart';

/// Backup files kept in memory instead of the system dialogs.
final class MemoryBackupFiles implements BackupFiles {
  Uint8List? stored;
  String? savedName;

  @override
  Future<bool> save(String fileName, Uint8List bytes) async {
    savedName = fileName;
    stored = bytes;
    return true;
  }

  @override
  Future<Uint8List?> open() async => stored;
}

Widget testApp(
  AppPaths paths, {
  BackupFiles? backup,
  DesktopIntegration? desktop,
  Intake? intake,
  TextRecognizer? ocr,
  ImageFiles? images,
}) => ProviderScope(
  overrides: [
    appPathsProvider.overrideWith((ref) async => paths),
    speechSetupProvider.overrideWith(
      (ref) async => SpeechSetup(voice: DeviceVoice(FakeVoiceEngine())),
    ),
    if (backup != null) backupFilesProvider.overrideWithValue(backup),
    desktopProvider.overrideWithValue(desktop ?? const NoDesktop()),
    intakeProvider.overrideWithValue(intake ?? const NoIntake()),
    textRecognizerProvider.overrideWithValue(ocr ?? const NoTextRecognizer()),
    if (images != null) imageFilesProvider.overrideWithValue(images),
  ],
  child: const QuickLookupApp(),
);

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

/// Lets route, dialog and sheet animations finish.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// Taps [finder] once it exists, then lets the animation finish.
Future<void> tapWhenThere(WidgetTester tester, Finder finder) async {
  await pumpUntil(tester, finder);
  await settle(tester);
  await tester.tap(finder);
  await settle(tester);
}

/// Lets real I/O started by the last tap finish.
Future<void> io(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await settle(tester);
}

Future<void> closeScope(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
}

/// Types [query] in the search box and waits for [expected].
Future<void> searchFor(
  WidgetTester tester,
  String query,
  Finder expected,
) async {
  await pumpUntil(tester, find.byKey(const Key('search-field')));
  await tester.enterText(find.byKey(const Key('search-field')), query);
  await tester.pump(const Duration(milliseconds: 300)); // Debounce.
  await pumpUntil(tester, expected);
}
