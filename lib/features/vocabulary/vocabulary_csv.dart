import 'dart:convert';
import 'dart:typed_data';

import '../../core/sdk/outcome.dart';
import '../../core/sdk/user_data.dart';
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

/// Rows of an RFC 4180 CSV text: comma separated, fields in double quotes
/// may hold commas, quotes ("") and line breaks. A leading byte order mark
/// is ignored, LF and CRLF line ends are both accepted, and empty lines are
/// skipped.
List<List<String>> parseCsv(String text) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var quoted = false;
  var i = text.startsWith('\uFEFF') ? 1 : 0;
  void endField() {
    row.add(field.toString());
    field.clear();
  }

  void endRow() {
    endField();
    if (!(row.length == 1 && row.single.isEmpty)) rows.add(row);
    row = <String>[];
  }

  for (; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        field.write(c);
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      endField();
    } else if (c == '\n') {
      endRow();
    } else if (c == '\r') {
      if (i + 1 < text.length && text[i + 1] == '\n') i++;
      endRow();
    } else {
      field.write(c);
    }
  }
  if (field.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}

/// What an import did.
final class WordListImport {
  const WordListImport({
    required this.added,
    required this.updated,
    required this.skipped,
  });

  /// Meanings that were not saved before.
  final int added;

  /// Meanings that were already saved; their tags and collections were
  /// merged and an empty note was filled.
  final int updated;

  /// Rows whose meaning is not in the installed dictionary, or without a
  /// `sense_id`.
  final int skipped;
}

/// Imports a word list written by [vocabularyCsv] (or edited in a
/// spreadsheet with the same header). Each row is matched by its
/// `sense_id`, so rows from other datasets are skipped, not guessed.
/// Nothing is deleted: tags and collections are added, a note is written
/// only where the saved word has none. Collections are created by name when
/// missing.
///
/// `Unavailable('not-a-word-list')` when the header has no `sense_id`.
Future<Outcome<WordListImport>> importWordList(
  UserData userData,
  List<int> bytes,
) async {
  final String text;
  try {
    text = utf8.decode(bytes);
  } on FormatException {
    return const Unavailable('not-a-word-list');
  }
  final rows = parseCsv(text);
  if (rows.isEmpty) return const Unavailable('not-a-word-list');
  final header = [for (final h in rows.first) h.trim().toLowerCase()];
  final senseCol = header.indexOf('sense_id');
  if (senseCol < 0) return const Unavailable('not-a-word-list');
  int col(String name) => header.indexOf(name);
  final tagsCol = col('tags');
  final noteCol = col('note');
  final collectionsCol = col('collections');
  String cell(List<String> row, int c) =>
      c >= 0 && c < row.length ? row[c].trim() : '';
  List<String> listCell(List<String> row, int c) => [
    for (final p in cell(row, c).split(';'))
      if (p.trim().isNotEmpty) p.trim(),
  ];

  final List<SavedItemView> before;
  switch (await userData.savedItems()) {
    case Ready(:final value):
      before = value;
    case Unavailable(:final reason):
      return Unavailable(reason);
    case Failed(:final message):
      return Failed(message);
  }
  final bySense = {for (final i in before) i.senseId: i};
  final collectionIds = switch (await userData.collections()) {
    Ready(:final value) => {for (final c in value) c.name: c.id},
    _ => <String, String>{},
  };

  var added = 0, updated = 0, skipped = 0;
  for (final row in rows.skip(1)) {
    final senseId = cell(row, senseCol);
    if (senseId.isEmpty) {
      skipped++;
      continue;
    }
    final existing = bySense[senseId];
    final String itemId;
    if (existing != null) {
      itemId = existing.id;
    } else {
      switch (await userData.save(senseId)) {
        case Ready(:final value):
          itemId = value;
        case _:
          skipped++;
          continue;
      }
    }
    for (final tag in listCell(row, tagsCol)) {
      if (existing == null || !existing.tags.contains(tag)) {
        await userData.addTag(itemId, tag);
      }
    }
    final note = cell(row, noteCol);
    if (note.isNotEmpty && (existing?.note ?? '').isEmpty) {
      await userData.setNote(itemId, note);
    }
    for (final name in listCell(row, collectionsCol)) {
      var id = collectionIds[name];
      if (id == null) {
        if (await userData.createCollection(name) case Ready(:final value)) {
          id = collectionIds[name] = value;
        } else {
          continue;
        }
      }
      await userData.setInCollection(itemId, id, member: true);
    }
    if (existing == null) {
      added++;
      bySense[senseId] = SavedItemView(
        id: itemId,
        senseId: senseId,
        headword: '',
        definition: '',
        createdAt: DateTime.now(),
        tags: listCell(row, tagsCol),
        note: note.isEmpty ? null : note,
        location: null,
      );
    } else {
      updated++;
    }
  }
  return Ready(
    WordListImport(added: added, updated: updated, skipped: skipped),
  );
}
