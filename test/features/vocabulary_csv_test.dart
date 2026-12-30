import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/sdk/views.dart';
import 'package:quicklookup/features/vocabulary/vocabulary_csv.dart';

SavedItemView _item(
  String id, {
  String headword = 'house',
  String definition = 'a building to live in',
  List<String> tags = const [],
  String? note,
  String? language = 'en',
}) => SavedItemView(
  id: id,
  senseId: 'sense-$id',
  headword: headword,
  definition: definition,
  createdAt: DateTime.utc(2026, 12, 30, 8, 5, 9),
  tags: tags,
  note: note,
  location: language == null
      ? null
      : SenseLocation(lexemeId: 'lex', headword: headword, language: language),
);

String _text(List<int> bytes) {
  expect(bytes.take(3), [0xEF, 0xBB, 0xBF], reason: 'UTF-8 byte order mark');
  return utf8.decode(bytes.skip(3).toList());
}

void main() {
  test('header and one row per saved meaning, CRLF line ends', () {
    final csv = _text(vocabularyCsv([_item('a'), _item('b')], const []));
    final lines = csv.split('\r\n');
    expect(lines.first, vocabularyCsvColumns.join(','));
    expect(lines, hasLength(4), reason: 'header, two rows, empty tail');
    expect(lines.last, isEmpty);
    expect(
      lines[1],
      'house,a building to live in,en,,,,2026-12-30T08:05:09.000Z,sense-a',
    );
  });

  test('tags, note and collections; collections sorted by name', () {
    final csv = _text(
      vocabularyCsv(
        [
          _item('a', tags: ['b1', 'home'], note: 'to revise'),
        ],
        const [
          CollectionView(id: 'c2', name: 'Week 2', itemIds: {'a'}),
          CollectionView(id: 'c1', name: 'Trip', itemIds: {'a', 'x'}),
          CollectionView(id: 'c3', name: 'Other', itemIds: {'x'}),
        ],
      ),
    );
    expect(
      csv.split('\r\n')[1],
      'house,a building to live in,en,"b1; home",to revise,"Trip; Week 2",'
      '2026-12-30T08:05:09.000Z,sense-a',
    );
  });

  test('commas, quotes and line breaks are quoted (RFC 4180)', () {
    expect(csvField('plain'), 'plain');
    expect(csvField('a, b'), '"a, b"');
    expect(csvField('say "hi"'), '"say ""hi"""');
    expect(csvField('two\nlines'), '"two\nlines"');
    expect(csvField(' padded '), '" padded "');
    expect(csvField(''), '');
  });

  test('Vietnamese and Chinese text round-trips as UTF-8', () {
    final csv = _text(
      vocabularyCsv([
        _item('a', headword: 'nhà', definition: 'ngôi nhà, căn nhà'),
        _item('b', headword: '学习', definition: 'to study', language: 'zh'),
      ], const []),
    );
    final lines = csv.split('\r\n');
    expect(lines[1], startsWith('nhà,"ngôi nhà, căn nhà",en,'));
    expect(lines[2], startsWith('学习,to study,zh,'));
  });

  test('a word whose pack is gone has no language', () {
    final csv = _text(vocabularyCsv([_item('a', language: null)], const []));
    expect(csv.split('\r\n')[1], startsWith('house,a building to live in,,'));
  });

  test('file name carries the date', () {
    expect(
      vocabularyCsvFileName(DateTime(2027, 1, 5)),
      'quicklookup-words-2027-01-05.csv',
    );
  });

  test('values that start like a formula are kept as text', () {
    expect(csvField('=1+1'), "'=1+1");
    expect(csvField('-ness'), "'-ness");
    expect(csvField('+44'), "'+44");
    expect(csvField('@home'), "'@home");
    expect(csvField('a-b'), 'a-b', reason: 'only the first character counts');
  });
}
