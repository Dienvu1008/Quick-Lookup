import 'dart:typed_data';

import 'package:lexicon_sdk/lexicon_sdk.dart';

import '../storage/backup_bundle.dart';
import '../storage/review_journal.dart';
import 'outcome.dart';
import 'views.dart';

/// Saved words, collections, tags, notes, lookup history and backup, all in
/// the SDK's User Database (ADR 0003). Created by `LookupGateway`.
final class UserData {
  UserData(this._sdk, this._logger, {this.journal});

  final LexiconSdk _sdk;
  final LkpLogger _logger;

  /// Carried in backups next to the User Database; null in tools that
  /// open the SDK without the app's data folder.
  final ReviewJournal? journal;

  SdkLearning get _l => _sdk.learning;

  Outcome<T> _out<T>(Result<T, LkpError> r) {
    switch (r) {
      case Success(:final value):
        return Ready(value);
      case Failure(:final error):
        _logger.log(LogEvent.fromError(error, level: LogLevel.warning));
        return switch (error) {
          NotFoundError() => const Unavailable('not-found'),
          ValidationError() => const Unavailable('invalid'),
          MigrationFailedError() => const Unavailable('bad-backup'),
          CapabilityUnavailableError() => const Unavailable('no-user-data'),
          _ => Failed(error.message),
        };
    }
  }

  Outcome<void> _done(Result<void, LkpError> r) => switch (_out(r)) {
    Ready() => const Ready(null),
    Unavailable(:final reason) => Unavailable(reason),
    Failed(:final message) => Failed(message),
  };

  StableId? _id(String id) => StableId.parse(id).valueOrNull;

  // --- Saved items -------------------------------------------------------------

  /// Every saved item, newest first, with where its sense is now.
  Future<Outcome<List<SavedItemView>>> savedItems() async {
    final r = await _l.listSavedItems();
    if (r case Failure()) return _out(r).cast();
    final items = [...r.valueOrNull!]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Ready([for (final i in items) await _view(i)]);
  }

  Future<SavedItemView> _view(SavedVocabularyItem i) async => SavedItemView(
    id: i.id.value,
    senseId: i.wordSenseId.value,
    headword: i.headwordSnapshot,
    definition: i.definitionSnapshot,
    createdAt: i.createdAt,
    tags: i.tags,
    note: i.note,
    location: i.isOrphaned ? null : await senseLocation(i.wordSenseId.value),
  );

  /// The entry [senseId] belongs to, or null when no installed pack has it.
  Future<SenseLocation?> senseLocation(String senseId) async {
    final id = _id(senseId);
    if (id == null) return null;
    final sense = (await _sdk.knowledge.getWordSense(id)).valueOrNull;
    if (sense == null) return null;
    final lexeme = (await _sdk.knowledge.getLexeme(sense.lexemeId)).valueOrNull;
    if (lexeme == null) return null;
    return SenseLocation(
      lexemeId: lexeme.id.value,
      headword: lexeme.lemma,
      language: lexeme.languageCode.tag,
    );
  }

  /// Saves [senseId]; saving it again returns the existing item.
  Future<Outcome<String>> save(String senseId) async {
    final id = _id(senseId);
    if (id == null) return const Unavailable('invalid');
    return switch (_out(await _l.saveWordSense(id))) {
      Ready(:final value) => Ready(value.id.value),
      Unavailable(:final reason) => Unavailable(reason),
      Failed(:final message) => Failed(message),
    };
  }

  Future<Outcome<void>> remove(String itemId) async {
    final id = _id(itemId);
    if (id == null) return const Unavailable('invalid');
    return _done(await _l.removeSavedItem(id));
  }

  Future<Outcome<void>> setNote(String itemId, String text) async {
    final id = _id(itemId);
    if (id == null) return const Unavailable('invalid');
    return _done(await _l.setNote(id, text.trim()));
  }

  Future<Outcome<void>> addTag(String itemId, String tag) async {
    final id = _id(itemId);
    final t = tag.trim();
    if (id == null || t.isEmpty) return const Unavailable('invalid');
    return _done(await _l.addTag(id, t));
  }

  Future<Outcome<void>> removeTag(String itemId, String tag) async {
    final id = _id(itemId);
    if (id == null) return const Unavailable('invalid');
    return _done(await _l.removeTag(id, tag));
  }

  // --- Collections -------------------------------------------------------------

  /// Every collection with its item ids, by name.
  Future<Outcome<List<CollectionView>>> collections() async {
    final r = await _l.listCollections();
    if (r case Failure()) return _out(r).cast();
    final out = <CollectionView>[];
    for (final c in r.valueOrNull!) {
      final items = (await _l.getCollectionItems(c.id)).valueOrNull ?? const [];
      out.add(
        CollectionView(
          id: c.id.value,
          name: c.name,
          itemIds: {for (final i in items) i.id.value},
        ),
      );
    }
    out.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return Ready(out);
  }

  Future<Outcome<String>> createCollection(String name) async {
    final n = name.trim();
    if (n.isEmpty) return const Unavailable('invalid');
    return switch (_out(await _l.createCollection(n))) {
      Ready(:final value) => Ready(value.id.value),
      Unavailable(:final reason) => Unavailable(reason),
      Failed(:final message) => Failed(message),
    };
  }

  Future<Outcome<void>> renameCollection(String id, String name) async {
    final c = _id(id);
    final n = name.trim();
    if (c == null || n.isEmpty) return const Unavailable('invalid');
    return _done(await _l.renameCollection(c, n));
  }

  Future<Outcome<void>> deleteCollection(String id) async {
    final c = _id(id);
    if (c == null) return const Unavailable('invalid');
    return _done(await _l.deleteCollection(c));
  }

  Future<Outcome<void>> setInCollection(
    String itemId,
    String collectionId, {
    required bool member,
  }) async {
    final i = _id(itemId);
    final c = _id(collectionId);
    if (i == null || c == null) return const Unavailable('invalid');
    return _done(
      member
          ? await _l.addToCollection(i, c)
          : await _l.removeFromCollection(i, c),
    );
  }

  // --- History -------------------------------------------------------------------

  /// Records that the first sense of [lexemeId] was looked up. Nothing is
  /// stored while history is off (the SDK checks the switch).
  Future<void> recordLookup({
    required String lexemeId,
    required String query,
    required String language,
    String? sentence,
    String kind = 'search',
  }) async {
    final id = _id(lexemeId);
    final lang = LanguageCode.parse(language).valueOrNull;
    if (id == null || lang == null) return;
    final senses = (await _sdk.knowledge.getSenses(id)).valueOrNull;
    if (senses == null || senses.isEmpty) return;
    final r = await _l.recordLookup(
      wordSenseId: senses.first.id,
      queryText: query,
      context: HistoryLookupContext(
        token: query,
        surroundingText: sentence ?? query,
        sourceLanguage: lang,
        kind: kind,
      ),
    );
    if (r case Failure(:final error)) {
      _logger.log(LogEvent.fromError(error, level: LogLevel.warning));
    }
  }

  /// History entries, newest first.
  Future<Outcome<List<HistoryEntryView>>> history() async {
    final r = await _l.getLookupHistory();
    if (r case Failure()) return _out(r).cast();
    final entries = [...r.valueOrNull!]
      ..sort((a, b) => b.lookedUpAt.compareTo(a.lookedUpAt));
    return Ready([
      for (final e in entries)
        HistoryEntryView(
          id: e.id.value,
          senseId: e.wordSenseId.value,
          query: e.queryText,
          sentence: e.context.surroundingText,
          language: e.context.sourceLanguage.tag,
          kind: e.context.kind,
          at: e.lookedUpAt,
        ),
    ]);
  }

  Future<Outcome<void>> deleteHistoryEntry(String id) async {
    final h = _id(id);
    if (h == null) return const Unavailable('invalid');
    return _done(await _l.deleteLookupHistoryEntry(h));
  }

  Future<Outcome<void>> clearHistory() async =>
      _done(await _l.clearLookupHistory());

  Future<bool> historyEnabled() async =>
      (await _l.isLookupHistoryEnabled()).valueOrNull ?? false;

  Future<Outcome<void>> setHistoryEnabled(bool on) async =>
      _done(await _l.setLookupHistoryEnabled(on));

  // --- Backup ----------------------------------------------------------------------

  /// The whole user data as one file (backup format 2, ADR 0008): the User
  /// Database and the review journal.
  Future<Outcome<Uint8List>> exportBackup() async {
    final db = _out(await _l.exportBackup());
    if (db is! Ready<Uint8List>) return db;
    final j = journal;
    return Ready(
      BackupBundle.pack(
        BackupParts(
          userDatabase: db.value,
          reviewJournal: j == null ? null : await j.bytes(),
        ),
      ),
    );
  }

  /// Replaces all user data with [data]. `Unavailable('bad-backup')` for a
  /// file that is not a backup or is newer than this app; nothing changes
  /// then. A backup of format 1 (before the review journal) keeps the
  /// current journal: it records ratings that were really made.
  Future<Outcome<void>> restoreBackup(Uint8List data) async {
    final BackupParts parts;
    try {
      parts = BackupBundle.unpack(data);
    } on FormatException {
      return const Unavailable('bad-backup');
    }
    final j = journal;
    final staged = j == null || parts.reviewJournal == null
        ? null
        : await j.stageReplacement(parts.reviewJournal!);
    final r = _done(await _l.restoreBackup(parts.userDatabase));
    if (staged != null) {
      if (r is Ready) {
        await j!.commitReplacement(staged);
      } else if (staged.existsSync()) {
        await staged.delete();
      }
    }
    return r;
  }
}

extension on Outcome<Object?> {
  Outcome<T> cast<T>() => switch (this) {
    Ready() => throw StateError('cast of a ready outcome'),
    Unavailable(:final reason) => Unavailable(reason),
    Failed(:final message) => Failed(message),
  };
}
