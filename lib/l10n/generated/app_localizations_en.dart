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
}
