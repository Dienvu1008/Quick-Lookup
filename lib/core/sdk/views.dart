import 'dart:typed_data';

/// App-level views of dictionary data. Features use these instead of SDK
/// types, so the SDK stays behind the gateway (ADR 0003). They are read-only
/// snapshots; they define no lexical model of their own (ADR 0001).

/// One search result.
final class SearchHit {
  const SearchHit({
    required this.lexemeId,
    required this.headword,
    required this.gloss,
    required this.language,
    required this.matchKind,
    required this.matchedField,
  });

  final String lexemeId;
  final String headword;
  final String gloss;
  final String language;

  /// `exact`, `exactFolded`, `prefix`, `fuzzy`, ... (SDK `MatchKind`).
  final String matchKind;

  /// `headword`, `translation`, `definition`, or `form` for a base form
  /// found from an inflected query.
  final String matchedField;
}

/// A translation of a sense into one display language.
final class TranslationView {
  const TranslationView({
    required this.text,
    required this.language,
    required this.isIndirect,
    this.via,
  });

  final String text;
  final String language;

  /// Reached through an English sense (German and Chinese to Vietnamese).
  final bool isIndirect;

  /// The English pivot definition of an indirect translation.
  final String? via;
}

/// An example sentence with its translations.
final class ExampleView {
  const ExampleView({
    required this.text,
    required this.language,
    required this.translations,
  });

  final String text;
  final String language;
  final List<({String text, String language})> translations;
}

final class SenseView {
  const SenseView({
    required this.id,
    required this.definition,
    required this.definitionLanguage,
    required this.translations,
    required this.examples,
  });

  final String id;
  final String definition;
  final String definitionLanguage;
  final List<TranslationView> translations;
  final List<ExampleView> examples;
}

final class IllustrationView {
  const IllustrationView({
    required this.bytes,
    required this.mediaType,
    required this.credit,
    required this.license,
  });

  final Uint8List bytes;
  final String mediaType;
  final String credit;
  final String license;
}

/// Everything the entry screen shows for one lexeme.
final class EntryView {
  const EntryView({
    required this.lexemeId,
    required this.headword,
    required this.language,
    required this.partOfSpeech,
    required this.pronunciations,
    required this.forms,
    required this.senses,
    required this.generalTranslations,
    required this.examples,
    required this.recordingCount,
    required this.illustrations,
    required this.sourceName,
    required this.sourceLicense,
    required this.sourceText,
  });

  final String lexemeId;
  final String headword;
  final String language;
  final String partOfSpeech;
  final List<({String ipa, String? region})> pronunciations;
  final List<({String text, String kind})> forms;
  final List<SenseView> senses;

  /// Translations of the lexeme as a whole (also those whose source does
  /// not name a sense).
  final List<TranslationView> generalTranslations;

  /// Corpus example sentences of the lexeme (not tied to a sense).
  final List<ExampleView> examples;
  final int recordingCount;
  final List<IllustrationView> illustrations;
  final String sourceName;
  final String sourceLicense;
  final String sourceText;
}

/// One token of a tokenized text (tap-to-lookup).
final class TokenView {
  const TokenView({required this.text, required this.start, required this.end});

  final String text;
  final int start;
  final int end;
}

/// A lookup candidate for a token in its sentence.
final class CandidateView {
  const CandidateView({
    required this.lexemeId,
    required this.lemma,
    required this.partOfSpeech,
    required this.matchKind,
    required this.firstDefinition,
    required this.senseCount,
  });

  final String lexemeId;
  final String lemma;
  final String partOfSpeech;

  /// `multiword`, `exactLemma`, `inflectedForm`, `separableVerb`,
  /// `compoundPart`, `characterPart` (SDK `LookupMatchKind`).
  final String matchKind;
  final String firstDefinition;
  final int senseCount;
}

/// Result of looking up one token, or a selected text.
final class LookupView {
  const LookupView({
    required this.query,
    required this.language,
    required this.candidates,
  });

  final String query;
  final String language;
  final List<CandidateView> candidates;
}

/// Every entry of one headword in one language.
final class HeadwordView {
  const HeadwordView({
    required this.headword,
    required this.language,
    required this.entries,
  });

  final String headword;
  final String language;
  final List<EntryView> entries;
}

/// A saved word sense with its user data (snapshot taken when saved).
final class SavedItemView {
  const SavedItemView({
    required this.id,
    required this.senseId,
    required this.headword,
    required this.definition,
    required this.createdAt,
    required this.tags,
    required this.note,
    required this.location,
  });

  final String id;
  final String senseId;

  /// Snapshots from the time the item was saved.
  final String headword;
  final String definition;
  final DateTime createdAt;
  final List<String> tags;
  final String? note;

  /// Where the sense is in the installed packs; null when it is not
  /// (orphaned after a dataset change, or its language was removed).
  final SenseLocation? location;

  bool get isAvailable => location != null;
}

/// The entry a word sense belongs to.
final class SenseLocation {
  const SenseLocation({
    required this.lexemeId,
    required this.headword,
    required this.language,
  });

  final String lexemeId;
  final String headword;
  final String language;
}

final class CollectionView {
  const CollectionView({
    required this.id,
    required this.name,
    required this.itemIds,
  });

  final String id;
  final String name;

  /// Saved item ids in the collection.
  final Set<String> itemIds;
}

/// One lookup history entry.
final class HistoryEntryView {
  const HistoryEntryView({
    required this.id,
    required this.senseId,
    required this.query,
    required this.sentence,
    required this.language,
    required this.kind,
    required this.at,
  });

  final String id;
  final String senseId;
  final String query;

  /// The sentence the word was tapped in; equals [query] for a search.
  final String sentence;
  final String language;

  /// `search` or the content kind of a tap-to-lookup (`example`, ...).
  final String kind;
  final DateTime at;
}

/// One data source of the installed packs, for the credits screen.
final class CreditView {
  const CreditView({
    required this.name,
    required this.version,
    required this.kind,
    required this.licenseId,
    required this.licenseUrl,
    required this.attribution,
    required this.sourceUrl,
    required this.packIds,
  });

  final String name;
  final String version;

  /// `content`, `selection`, `audio`, `media` or `annotations`.
  final String kind;
  final String licenseId;
  final String licenseUrl;
  final String attribution;
  final String sourceUrl;
  final List<String> packIds;
}

/// A license text that must be shown in full with the data.
final class LicenseTextView {
  const LicenseTextView({required this.title, required this.text});

  final String title;
  final String text;
}

/// How well the user recalled a card. FSRS names; the SDK maps them to its
/// own rating scale.
enum ReviewGrade { again, hard, good, easy }

/// One flashcard of a review session. Front and back are the snapshots taken
/// when the word was saved (SDK `Flashcard`).
final class FlashcardView {
  const FlashcardView({
    required this.id,
    required this.savedItemId,
    required this.front,
    required this.back,
    required this.dueAt,
    this.language,
  });

  final String id;
  final String savedItemId;
  final String front;
  final String back;

  /// When the card is next due. At or before now means it can be shown.
  final DateTime dueAt;

  /// Language tag of the word, when its entry is still installed; used to
  /// pronounce the front.
  final String? language;
}
