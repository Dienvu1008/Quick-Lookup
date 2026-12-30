import 'dart:convert';
import 'dart:typed_data';

/// The parts of a backup file.
final class BackupParts {
  const BackupParts({required this.userDatabase, this.reviewJournal});

  /// The SDK's User Database image (`exportBackup`).
  final Uint8List userDatabase;

  /// The review journal, or null in a backup made before it existed.
  final Uint8List? reviewJournal;
}

/// Backup file format 2: a header line `QLBACKUP 2`, one JSON line naming
/// the parts and their byte lengths, then the parts one after the other.
/// Format 1 is the bare User Database image of app versions up to 1.0.0;
/// it is still read (ADR 0008).
abstract final class BackupBundle {
  static const _magic = 'QLBACKUP 2\n';

  static Uint8List pack(BackupParts parts) {
    final journal = parts.reviewJournal ?? Uint8List(0);
    final header = jsonEncode({
      'parts': [
        {'name': 'user.sqlite', 'length': parts.userDatabase.length},
        {'name': 'review_journal.jsonl', 'length': journal.length},
      ],
    });
    return Uint8List.fromList([
      ...ascii.encode(_magic),
      ...utf8.encode('$header\n'),
      ...parts.userDatabase,
      ...journal,
    ]);
  }

  /// The parts of [data]. A file that does not start with the format 2
  /// header is taken as format 1 (the User Database alone; the SDK checks
  /// it). Throws [FormatException] for a damaged format 2 file.
  static BackupParts unpack(Uint8List data) {
    final magic = ascii.encode(_magic);
    final isV2 =
        data.length >= magic.length &&
        Iterable<int>.generate(magic.length).every((i) => data[i] == magic[i]);
    if (!isV2) return BackupParts(userDatabase: data);
    final headerEnd = data.indexOf(0x0A, magic.length);
    if (headerEnd < 0) throw const FormatException('No backup header');
    final Object? header;
    try {
      header = jsonDecode(utf8.decode(data.sublist(magic.length, headerEnd)));
    } on FormatException {
      throw const FormatException('Bad backup header');
    }
    final list = header is Map ? header['parts'] : null;
    if (list is! List) throw const FormatException('Bad backup header');
    var at = headerEnd + 1;
    final parts = <String, Uint8List>{};
    for (final p in list) {
      final name = p is Map ? p['name'] : null;
      final length = p is Map ? p['length'] : null;
      if (name is! String || length is! int || length < 0) {
        throw const FormatException('Bad backup part');
      }
      if (at + length > data.length) {
        throw const FormatException('Backup is cut short');
      }
      parts[name] = Uint8List.sublistView(data, at, at + length);
      at += length;
    }
    final db = parts['user.sqlite'];
    if (db == null || db.isEmpty) {
      throw const FormatException('Backup has no user database');
    }
    return BackupParts(
      userDatabase: Uint8List.fromList(db),
      reviewJournal: parts['review_journal.jsonl'] == null
          ? null
          : Uint8List.fromList(parts['review_journal.jsonl']!),
    );
  }
}
