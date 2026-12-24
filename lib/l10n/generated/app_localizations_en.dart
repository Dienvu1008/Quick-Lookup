// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Quick Lookup';

  @override
  String get preparingDictionary => 'Preparing the dictionary…';

  @override
  String get preparingHint =>
      'The first start after an update checks every dictionary file once. This can take up to a minute.';

  @override
  String dictionaryReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dictionary packs ready',
      one: '1 dictionary pack ready',
    );
    return '$_temp0';
  }

  @override
  String languagesLabel(String languages) {
    return 'Languages: $languages';
  }

  @override
  String get packProblemsTitle => 'Some dictionary files could not be used';

  @override
  String packProblem(String packId, String issue) {
    return '$packId: $issue';
  }

  @override
  String get noDictionaryInstalled => 'No dictionary is installed yet.';

  @override
  String get dictionaryFailed => 'The dictionary could not be opened.';

  @override
  String get retry => 'Retry';

  @override
  String get pronunciationTitle => 'Try pronunciation';

  @override
  String get playedRecording => 'Played a recording';

  @override
  String get playedDeviceVoice => 'Played the device voice';

  @override
  String get noVoice =>
      'No voice for this language is installed on this device. You can add one in the system\'s text-to-speech settings.';

  @override
  String get pronunciationFailed => 'Pronunciation is not available.';

  @override
  String get languagesButton => 'Languages';

  @override
  String get languagesTitle => 'Dictionary languages';

  @override
  String languageName(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'en': 'English',
      'vi': 'Vietnamese',
      'de': 'German',
      'zh': 'Chinese',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get stateInstalled => 'Installed';

  @override
  String get stateNotInstalled => 'Not installed';

  @override
  String stateDownloading(int percent) {
    return 'Downloading $percent%';
  }

  @override
  String get statePending => 'Waiting to download';

  @override
  String get stateWaitingForWifi => 'Waiting for Wi-Fi';

  @override
  String get stateNeedsConfirmation => 'Needs your confirmation in Google Play';

  @override
  String get stateFailed => 'Download failed';

  @override
  String get stateUnknown => 'Status unknown';

  @override
  String get install => 'Install';

  @override
  String get remove => 'Remove';

  @override
  String get audioLabel => 'Recordings';

  @override
  String get englishNeeded =>
      'German and Chinese show Vietnamese meanings through English, so English is installed with them.';

  @override
  String englishInUse(String languages) {
    return 'English is needed by $languages. Remove those first.';
  }

  @override
  String get languagesNotManaged =>
      'All languages are included in this version of the app.';

  @override
  String get repair => 'Repair';

  @override
  String get repairStarted => 'Downloading the affected files again…';

  @override
  String get repairWindows =>
      'Repair the app in Windows Settings: Apps, Installed apps, Quick Lookup Dictionary, Advanced options, Repair.';

  @override
  String get stateNotInBuild => 'Not included in this build';

  @override
  String get downloadFailed =>
      'The download could not start. Check the connection and try again.';

  @override
  String get searchHint => 'Search a word or phrase';

  @override
  String get allLanguages => 'All';

  @override
  String get noResults => 'No entries found.';

  @override
  String get suggestions => 'Suggestions';

  @override
  String baseFormOf(String query) {
    return 'base form of “$query”';
  }

  @override
  String get statusButton => 'Dictionary status';

  @override
  String get pronounce => 'Pronounce';

  @override
  String get formsTitle => 'Forms';

  @override
  String get translationsTitle => 'Translations';

  @override
  String viaEnglish(String definition) {
    return 'via English: $definition';
  }

  @override
  String get examplesTitle => 'Examples';

  @override
  String get lookUpWords => 'Look up words in this sentence';

  @override
  String get tapAWord => 'Tap a word or phrase to look it up.';

  @override
  String noEntryForWord(String word) {
    return 'No entry for “$word”.';
  }

  @override
  String moreSenses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more meanings',
      one: '1 more meaning',
    );
    return '$_temp0';
  }

  @override
  String get showDetails => 'Show translations and examples';

  @override
  String sourceLabel(String name, String license) {
    return 'Source: $name ($license)';
  }

  @override
  String recordings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recordings',
      one: '1 recording',
      zero: 'no recording',
    );
    return '$_temp0';
  }

  @override
  String matchKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'multiword': 'phrase',
      'exactLemma': 'word',
      'inflectedForm': 'form of',
      'separableVerb': 'separable verb',
      'compoundPart': 'part of the compound',
      'characterPart': 'character',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get entryNotFound =>
      'This entry is not available in the installed packs.';

  @override
  String get otherEntriesTitle => 'Other entries';

  @override
  String get picturesTitle => 'Pictures';

  @override
  String pictureCredit(String credit, String license) {
    return '$credit ($license)';
  }
}
