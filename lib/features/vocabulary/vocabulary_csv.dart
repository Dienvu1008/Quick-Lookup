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

/// Separator of several tags or collections in one field. A tag or
/// collection name that itself holds "; " is split on import; the export
/// keeps it as is.
const csvListSeparator = '; ';

/// Saved words as CSV (RFC 4180): one row per saved meaning, comma
/// separated, fields quoted when needed, CRLF line ends. Tags and
/// collections are joined with [csvListSeparator]. The bytes are UTF-8 with
/// a byte order mark, so that spreadsheet apps show Vietnamese and Chinese
/// correctly.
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
      i.tags.join(csvListSeparator),
      i.note ?? '',
      names.join(csvListSeparator),
      i.createdAt.toUtc().toIso8601String(),
      i.senseId,
    ];
    out
      ..write(row.map(csvField).join(','))
      ..write('\r\n');
  }
  return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('$out')]);
}

/// Characters that make a spreadsheet read a cell as a formula.
const _formulaStarts = {'=', '+', '-', '@', '\t', '\r'};

/// One CSV field. A value that starts like a formula (`=`, `+`, `-`, `@`,
/// tab, carriage return) gets a leading apostrophe, so spreadsheet apps
/// show it as text instead of running it (OWASP CSV injection); the import
/// removes it again. The field is quoted when it holds a comma, a quote, a
/// line break or leading or trailing spaces; quotes inside are doubled.
String csvField(String value) {
  final safe = value.isNotEmpty && _formulaStarts.contains(value[0])
      ? "'$value"
      : value;
  final needsQuotes = safe.contains(RegExp('[,;"\r\n]')) || safe.trim() != safe;
  if (!needsQuotes) return safe;
  return '"${safe.replaceAll('"', '""')}"';
}

/// Undoes the formula guard of [csvField].
String _unguard(String value) =>
    value.length > 1 && value[0] == "'" && _formulaStarts.contains(value[1])
    ? value.substring(1)
    : value;

/// File name with the date, e.g. `quicklookup-words-2026-12-30.csv`.
String vocabularyCsvFileName(DateTime now) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'quicklookup-words-${now.year}-${two(now.month)}-${two(now.day)}.csv';
}

/// The text of a CSV file: UTF-8 (with or without a byte order mark) or
/// UTF-16 with a byte order mark, as spreadsheet apps write them. Null for
/// anything else.
String? decodeCsvBytes(List<int> bytes) {
  if (bytes.length >= 2) {
    final le = bytes[0] == 0xFF && bytes[1] == 0xFE;
    final be = bytes[0] == 0xFE && bytes[1] == 0xFF;
    if (le || be) {
      if (bytes.length.isOdd) return null;
      final units = <int>[
        for (var i = 2; i < bytes.length; i += 2)
          le ? bytes[i] | (bytes[i + 1] << 8) : (bytes[i] << 8) | bytes[i + 1],
      ];
      return String.fromCharCodes(units);
    }
  }
  try {
    final text = utf8.decode(bytes);
    return text.startsWith('\uFEFF') ? text.substring(1) : text;
  } on FormatException {
    return null;
  }
}

/// The field separator of a CSV text: the one of `,`, `;` and tab that
/// occurs most often outside quotes in the first line. Spreadsheet apps in
/// Vietnamese or German write `;`.
String detectCsvDelimiter(String text) {
  final counts = {',': 0, ';': 0, '\t': 0};
  var quoted = false;
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (c == '"') {
      quoted = !quoted;
    } else if (!quoted && (c == '\n' || c == '\r')) {
      break;
    } else if (!quoted && counts.containsKey(c)) {
      counts[c] = counts[c]! + 1;
    }
  }
  var best = ',';
  for (final e in counts.entries) {
    if (e.value > counts[best]!) best = e.key;
  }
  return best;
}

/// Rows of an RFC 4180 CSV text. A double quote starts a quoted field only
/// at the start of a field; inside it, `""` is a quote and commas and line
/// breaks are text. A quote in the middle of an unquoted field is text.
/// LF and CRLF line ends are both accepted, empty lines are skipped, and a
/// leading byte order mark is ignored. Throws [FormatException] when a
/// quoted field is never closed.
List<List<String>> parseCsv(String text, {String delimiter = ','}) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var quoted = false;
  var fieldStart = true;
  var i = text.startsWith('\uFEFF') ? 1 : 0;
  void endField() {
    row.add(field.toString());
    field.clear();
    fieldStart = true;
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
    } else if (c == '"' && fieldStart) {
      quoted = true;
      fieldStart = false;
    } else if (c == delimiter) {
      endField();
    } else if (c == '\n') {
      endRow();
    } else if (c == '\r') {
      if (i + 1 < text.length && text[i + 1] == '\n') i++;
      endRow();
    } else {
      field.write(c);
      fieldStart = false;
    }
  }
  if (quoted) throw const FormatException('Unterminated quoted field');
  if (field.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}

/// What an import did.
final class WordListImport {
  const WordListImport({
    required this.added,
    required this.updated,
    required this.skipped,
    this.incomplete = 0,
  });

  /// Meanings that were not saved before.
  final int added;

  /// Meanings that were already saved; their tags and collections were
  /// merged and an empty note was filled.
  final int updated;

  /// Rows whose meaning is not in the installed dictionary, or without a
  /// `sense_id`.
  final int skipped;

  /// Rows of [added] or [updated] where a tag, the note or a collection
  /// could not be written.
  final int incomplete;
}

/// Imports a word list written by [vocabularyCsv] (or edited in a
/// spreadsheet with the same header, saved with `,`, `;` or tab, as UTF-8
/// or UTF-16). Each row is matched by its `sense_id`, so rows from other
/// datasets are skipped, not guessed. Nothing is deleted: tags and
/// collections are added, a note is written only where the saved word has
/// none. Collections are created by name when missing.
///
/// `Unavailable('not-a-word-list')` when the file cannot be read as text,
/// has an unclosed quote, or its header has no `sense_id`. Nothing is
/// written then. A failure to read the current words or collections stops
/// the import before anything is written.
Future<Outcome<WordListImport>> importWordList(
  UserData userData,
  List<int> bytes,
) async {
  final text = decodeCsvBytes(bytes);
  if (text == null) return const Unavailable('not-a-word-list');
  final List<List<String>> rows;
  try {
    rows = parseCsv(text, delimiter: detectCsvDelimiter(text));
  } on FormatException {
    return const Unavailable('not-a-word-list');
  }
  if (rows.isEmpty) return const Unavailable('not-a-word-list');
  final header = [for (final h in rows.first) h.trim().toLowerCase()];
  final senseCol = header.indexOf('sense_id');
  if (senseCol < 0) return const Unavailable('not-a-word-list');
  int col(String name) => header.indexOf(name);
  final tagsCol = col('tags');
  final noteCol = col('note');
  final collectionsCol = col('collections');
  String cell(List<String> row, int c) =>
      c >= 0 && c < row.length ? _unguard(row[c].trim()) : '';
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
  final Map<String, String> collectionIds;
  switch (await userData.collections()) {
    case Ready(:final value):
      collectionIds = {for (final c in value) c.name: c.id};
    case Unavailable(:final reason):
      return Unavailable(reason);
    case Failed(:final message):
      return Failed(message);
  }
  final bySense = {for (final i in before) i.senseId: i};
  // Tags and note as they are now, also for items added by this import.
  final tagsOf = {
    for (final i in before) i.id: {...i.tags},
  };
  final hasNote = {
    for (final i in before)
      if ((i.note ?? '').isNotEmpty) i.id,
  };

  var added = 0, updated = 0, skipped = 0, incomplete = 0;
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
    var ok = true;
    final tags = tagsOf.putIfAbsent(itemId, () => {});
    for (final tag in listCell(row, tagsCol)) {
      if (tags.contains(tag)) continue;
      if (await userData.addTag(itemId, tag) is Ready) {
        tags.add(tag);
      } else {
        ok = false;
      }
    }
    final note = cell(row, noteCol);
    if (note.isNotEmpty && !hasNote.contains(itemId)) {
      if (await userData.setNote(itemId, note) is Ready) {
        hasNote.add(itemId);
      } else {
        ok = false;
      }
    }
    for (final name in listCell(row, collectionsCol)) {
      var id = collectionIds[name];
      if (id == null) {
        if (await userData.createCollection(name) case Ready(:final value)) {
          id = collectionIds[name] = value;
        } else {
          ok = false;
          continue;
        }
      }
      if (await userData.setInCollection(itemId, id, member: true) is! Ready) {
        ok = false;
      }
    }
    if (!ok) incomplete++;
    if (existing == null) {
      added++;
      bySense[senseId] = SavedItemView(
        id: itemId,
        senseId: senseId,
        headword: '',
        definition: '',
        createdAt: DateTime.now(),
        tags: const [],
        note: null,
        location: null,
      );
    } else {
      updated++;
    }
  }
  return Ready(
    WordListImport(
      added: added,
      updated: updated,
      skipped: skipped,
      incomplete: incomplete,
    ),
  );
}
