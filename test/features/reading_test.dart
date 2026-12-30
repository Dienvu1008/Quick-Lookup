import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/platform/ocr.dart';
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
  testWidgets('read a text and tap a word to see it in its sentence', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await tapWhenThere(tester, find.byKey(const Key('open-reading')));
    await pumpUntil(tester, find.byKey(const Key('reading-input')));

    await tester.enterText(
      find.byKey(const Key('reading-input')),
      'We have a small house. Birds look at the river.',
    );
    await settle(tester);
    // The language is guessed from the text.
    final english = tester.widget<ChoiceChip>(
      find.byKey(const Key('reading-lang-en')),
    );
    expect(english.selected, isTrue);

    await tester.tap(find.byKey(const Key('reading-start')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-text')));
    expect(find.byKey(const Key('reading-text')), findsOneWidget);

    await tester.tapOnText(find.textRange.ofSubstring('house'));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-candidate-house')));
    expect(find.text('a building to live in'), findsOneWidget);
    // The Vietnamese translation follows once the entry is read.
    await pumpUntil(tester, find.byKey(const Key('reading-vi-house')));
    expect(find.byKey(const Key('reading-vi-house')), findsOneWidget);
    expect(find.textContaining('nhà'), findsOneWidget);

    // A word of the second sentence, looked up in that sentence.
    await tester.tapOnText(find.textRange.ofSubstring('look at'));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-candidate-look')));
    expect(find.text('to use the eyes'), findsOneWidget);

    // Opening a candidate shows its entry.
    await tester.tapOnText(find.textRange.ofSubstring('house'));
    await io(tester);
    await tapWhenThere(
      tester,
      find.byKey(const Key('reading-candidate-house')),
    );
    await pumpUntil(tester, find.text('a building to live in'));
    expect(find.byKey(const Key('reading-text')), findsNothing);

    await closeScope(tester);
  });

  testWidgets('the Words tab lists the words and saves them to a collection', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await tapWhenThere(tester, find.byKey(const Key('open-reading')));
    await pumpUntil(tester, find.byKey(const Key('reading-input')));
    await tester.enterText(
      find.byKey(const Key('reading-input')),
      'The house is old. A house, a zorblax.',
    );
    await tester.tap(find.byKey(const Key('reading-lang-en')));
    await tester.tap(find.byKey(const Key('reading-start')));
    await io(tester);
    await tapWhenThere(tester, find.byKey(const Key('reading-tab-words')));

    // Repeats are one row; the lookups finish one after the other.
    await pumpUntil(tester, find.byKey(const Key('reading-not-found-zorblax')));
    expect(find.byKey(const Key('reading-word-house')), findsOneWidget);
    expect(find.text('×2'), findsWidgets);
    await pumpUntil(tester, find.text('a building to live in'));

    // Only words not in the dictionary.
    await tester.tap(find.byKey(const Key('reading-filter-notFound')));
    await settle(tester);
    expect(find.byKey(const Key('reading-word-zorblax')), findsOneWidget);
    expect(find.byKey(const Key('reading-word-house')), findsNothing);
    await tester.tap(find.byKey(const Key('reading-filter-all')));
    await settle(tester);

    // Select one word, save it into a new collection.
    await tester.tap(find.byKey(const Key('reading-word-house')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('reading-save-selected')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('pick-new')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('ask-text')), 'Reading');
    await tester.tap(find.byKey(const Key('ask-ok')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-saved-house')));
    expect(find.textContaining('Saved 1, already saved 0'), findsOneWidget);
    expect(find.byKey(const Key('reading-saved-house')), findsOneWidget);

    // The passage is still there on the Text tab.
    await tester.tap(find.byKey(const Key('reading-tab-text')));
    await settle(tester);
    expect(find.textContaining('zorblax', findRichText: true), findsWidgets);

    // The word is in the collection.
    await tester.pageBack();
    await settle(tester);
    await tapWhenThere(tester, find.byKey(const Key('open-saved')));
    await tapWhenThere(tester, find.byKey(const Key('tab-collections')));
    await pumpUntil(tester, find.byKey(const Key('collection-Reading')));
    expect(find.text('1 word'), findsOneWidget);

    await closeScope(tester);
  });

  testWidgets('text from an image is shown for checking, then read', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    final ocr = FakeTextRecognizer(
      installed: const ['en-US', 'vi'],
      outcome: const OcrText('We have a small\nhouse.', 'en-US'),
    );
    await tester.pumpWidget(
      testApp(
        _paths(bundle),
        ocr: ocr,
        images: FakeImageFiles(Uint8List.fromList([1, 2, 3])),
      ),
    );
    await tapWhenThere(tester, find.byKey(const Key('open-reading')));
    await pumpUntil(tester, find.byKey(const Key('reading-ocr-file')));

    // No image on the clipboard: explained.
    await tester.tap(find.byKey(const Key('reading-ocr-clipboard')));
    await io(tester);
    expect(find.textContaining('The clipboard holds no image'), findsOneWidget);

    // English chosen: the English OCR language is asked for.
    await tester.tap(find.byKey(const Key('reading-lang-en')));
    await tester.tap(find.byKey(const Key('reading-ocr-file')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-ocr-preview')));
    expect(ocr.requests, ['en-US']);
    // OCR lines of one paragraph are one line, ready for checking.
    expect(find.text('We have a small house.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('reading-start')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-text')));
    await tester.tapOnText(find.textRange.ofSubstring('house'));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-candidate-house')));
    expect(find.byKey(const Key('reading-candidate-house')), findsOneWidget);

    await closeScope(tester);
  });

  testWidgets('no OCR language for the chosen language: told, profile used', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bundle = await _bundle(tester);
    final ocr = FakeTextRecognizer(
      installed: const ['en-US'],
      outcome: const OcrText('Tôi ở nhà.', 'en-US'),
    );
    await tester.pumpWidget(
      testApp(
        _paths(bundle),
        ocr: ocr,
        images: FakeImageFiles(Uint8List.fromList([1])),
      ),
    );
    await tapWhenThere(tester, find.byKey(const Key('open-reading')));
    await pumpUntil(tester, find.byKey(const Key('reading-lang-vi')));
    await tester.tap(find.byKey(const Key('reading-lang-vi')));
    await tester.tap(find.byKey(const Key('reading-ocr-file')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-ocr-preview')));
    expect(ocr.requests, [null]);
    expect(
      find.textContaining('Windows has no text recognition for Vietnamese'),
      findsOneWidget,
    );

    // Removing the image clears its text too.
    await tester.tap(find.byKey(const Key('reading-ocr-clear')));
    await settle(tester);
    expect(find.byKey(const Key('reading-ocr-preview')), findsNothing);
    expect(find.text('Tôi ở nhà.'), findsNothing);

    await closeScope(tester);
  });

  testWidgets('without OCR on the platform there are no image buttons', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await tapWhenThere(tester, find.byKey(const Key('open-reading')));
    await pumpUntil(tester, find.byKey(const Key('reading-input')));
    expect(find.byKey(const Key('reading-ocr-file')), findsNothing);
    expect(find.byKey(const Key('reading-ocr-clipboard')), findsNothing);
    await closeScope(tester);
  });

  testWidgets('a word without an entry says so; edit returns to the text', (
    tester,
  ) async {
    final bundle = await _bundle(tester);
    await tester.pumpWidget(testApp(_paths(bundle)));
    await tapWhenThere(tester, find.byKey(const Key('open-reading')));
    await pumpUntil(tester, find.byKey(const Key('reading-input')));
    await tester.enterText(
      find.byKey(const Key('reading-input')),
      'Zorblax is not a word.',
    );
    await tester.tap(find.byKey(const Key('reading-lang-en')));
    await tester.tap(find.byKey(const Key('reading-start')));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-text')));

    await tester.tapOnText(find.textRange.ofSubstring('Zorblax'));
    await io(tester);
    await pumpUntil(tester, find.byKey(const Key('reading-no-entry')));
    expect(find.byKey(const Key('reading-no-entry')), findsOneWidget);

    await tester.tap(find.byKey(const Key('reading-edit')));
    await settle(tester);
    expect(find.text('Zorblax is not a word.'), findsOneWidget);

    await closeScope(tester);
  });
}
