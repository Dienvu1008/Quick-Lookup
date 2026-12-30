import 'dart:convert';
import 'dart:typed_data';

import '../../core/sdk/views.dart';

/// Columns of the word list export, in order.
const vocabularyCsvColumns = [
  'headword',
  'definition',
  'language',
  'tags',
  'note',
  'collections',
  'saved_at',
  'sense_id',
];

/// Saved words as CSV (RFC 4180): one row per saved meaning, comma
/// separated, fields quoted when needed, CRLF line ends. Tags and
/// collections are joined with "; ". The bytes are UTF-8 with a byte order
/// mark, so that spreadsheet apps show Vietnamese and Chinese correctly.
///
/// [collections] gives the collections an item belongs to. `language` is
/// empty when the word's pack is no longer installed.
Uint8List vocabularyCsv(
  List<SavedItemView> items,
  List<CollectionView> collections,
) {
  final out = StringBuffer()
    ..write(vocabularyCsvColumns.join(','))
    ..write('\r\n');
  for (final i in items) {
    final names = [
      for (final c in collections)
        if (c.itemIds.contains(i.id)) c.name,
    ]..sort();
    final row = [
      i.headword,
      i.definition,
      i.location?.language ?? '',
      i.tags.join('; '),
      i.note ?? '',
      names.join('; '),
      i.createdAt.toUtc().toIso8601String(),
      i.senseId,
    ];
    out
      ..write(row.map(csvField).join(','))
      ..write('\r\n');
  }
  return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('$out')]);
}

/// One CSV field: quoted when it holds a comma, a quote, a line break or
/// leading or trailing spaces; quotes inside are doubled.
String csvField(String value) {
  final needsQuotes =
      value.contains(RegExp('[,"\r\n]')) || value.trim() != value;
  if (!needsQuotes) return value;
  return '"${value.replaceAll('"', '""')}"';
}

/// File name with the date, e.g. `quicklookup-words-2026-12-30.csv`.
String vocabularyCsvFileName(DateTime now) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'quicklookup-words-${now.year}-${two(now.month)}-${two(now.day)}.csv';
}
