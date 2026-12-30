import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// One stored rating. The SDK schedules the card and keeps its own review
/// history, which it cannot hand out (LKP proposal L13); this journal is
/// the app's copy for statistics only and never feeds the scheduler
/// (ADR 0008).
final class ReviewEvent {
  const ReviewEvent({
    required this.id,
    required this.cardId,
    required this.savedItemId,
    required this.grade,
    required this.at,
    required this.utcOffsetMinutes,
    required this.nextDueAt,
    this.collectionId,
  });

  /// The SDK's review history id of this rating: unique, so an event
  /// written twice is counted once.
  final String id;
  final String cardId;
  final String savedItemId;

  /// `again`, `hard`, `good` or `easy`.
  final String grade;

  /// When the rating was stored, in UTC.
  final DateTime at;

  /// The device's offset from UTC at that moment, so that the event keeps
  /// its local day across time zone and daylight saving changes.
  final int utcOffsetMinutes;

  /// When the card is due next, as the SDK scheduled it.
  final DateTime nextDueAt;

  /// The collection being reviewed, or null for a review of all cards.
  final String? collectionId;

  /// The calendar day on the device when the rating was made.
  DateTime get localDay {
    final local = at.toUtc().add(Duration(minutes: utcOffsetMinutes));
    return DateTime.utc(local.year, local.month, local.day);
  }

  Map<String, Object?> toJson() => {
    'v': 1,
    'id': id,
    'card': cardId,
    'item': savedItemId,
    'grade': grade,
    'at': at.toUtc().toIso8601String(),
    'offset': utcOffsetMinutes,
    'due': nextDueAt.toUtc().toIso8601String(),
    if (collectionId != null) 'collection': collectionId,
  };

  /// Null for a line that is not a valid event of a known version.
  static ReviewEvent? fromJson(Object? json) {
    if (json is! Map<String, Object?> || json['v'] != 1) return null;
    final id = json['id'], card = json['card'], item = json['item'];
    final grade = json['grade'], offset = json['offset'];
    final at = DateTime.tryParse('${json['at']}');
    final due = DateTime.tryParse('${json['due']}');
    final collection = json['collection'];
    if (id is! String ||
        card is! String ||
        item is! String ||
        grade is! String ||
        offset is! int ||
        at == null ||
        due == null ||
        (collection != null && collection is! String)) {
      return null;
    }
    return ReviewEvent(
      id: id,
      cardId: card,
      savedItemId: item,
      grade: grade,
      at: at.toUtc(),
      utcOffsetMinutes: offset,
      nextDueAt: due.toUtc(),
      collectionId: collection as String?,
    );
  }
}

/// The review journal: one JSON object per line in `review_journal.jsonl`
/// in the data directory, only ever appended to. Backups carry it next to
/// the User Database.
final class ReviewJournal {
  ReviewJournal(this.file);

  final File file;

  static const fileName = 'review_journal.jsonl';

  /// Appends [event] unless an event with its id is already stored.
  Future<void> append(ReviewEvent event) async {
    final known = await _ids();
    if (!known.add(event.id)) return;
    file.parent.createSync(recursive: true);
    await file.writeAsString(
      '${jsonEncode(event.toJson())}\n',
      mode: FileMode.append,
      flush: true,
    );
  }

  Set<String>? _idCache;

  Future<Set<String>> _ids() async =>
      _idCache ??= {for (final e in await events()) e.id};

  /// Every stored event, oldest first, each id once. Lines that cannot be
  /// read (for example a line cut by a crash) are skipped.
  Future<List<ReviewEvent>> events() async {
    if (!file.existsSync()) return const [];
    final seen = <String>{};
    final out = <ReviewEvent>[];
    for (final line in await file.readAsLines()) {
      if (line.trim().isEmpty) continue;
      Object? json;
      try {
        json = jsonDecode(line);
      } on FormatException {
        continue;
      }
      final e = ReviewEvent.fromJson(json);
      if (e != null && seen.add(e.id)) out.add(e);
    }
    out.sort((a, b) => a.at.compareTo(b.at));
    return out;
  }

  /// The journal file as it is, for a backup. Empty when there is none.
  Future<Uint8List> bytes() async =>
      file.existsSync() ? await file.readAsBytes() : Uint8List(0);

  /// Writes [data] next to the journal, to be made current by
  /// [commitReplacement] once the rest of a restore succeeded.
  Future<File> stageReplacement(Uint8List data) async {
    file.parent.createSync(recursive: true);
    final tmp = File('${file.path}.restore');
    await tmp.writeAsBytes(data, flush: true);
    return tmp;
  }

  Future<void> commitReplacement(File staged) async {
    _idCache = null;
    for (var attempt = 1; ; attempt++) {
      try {
        await staged.rename(file.path);
        return;
      } on FileSystemException {
        if (attempt == 5) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 50 * attempt));
      }
    }
  }
}
