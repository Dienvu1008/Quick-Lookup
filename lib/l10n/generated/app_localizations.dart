import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi'),
  ];

  /// Application name shown in the title bar.
  ///
  /// In en, this message translates to:
  /// **'Quick Lookup'**
  String get appTitle;

  /// Shown while the packs are opened and verified.
  ///
  /// In en, this message translates to:
  /// **'Preparing the dictionary…'**
  String get preparingDictionary;

  /// No description provided for @preparingHint.
  ///
  /// In en, this message translates to:
  /// **'The first start after an update checks every dictionary file once. This can take up to a minute.'**
  String get preparingHint;

  /// No description provided for @dictionaryReady.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dictionary pack ready} other{{count} dictionary packs ready}}'**
  String dictionaryReady(int count);

  /// No description provided for @languagesLabel.
  ///
  /// In en, this message translates to:
  /// **'Languages: {languages}'**
  String languagesLabel(String languages);

  /// No description provided for @packProblemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Some dictionary files could not be used'**
  String get packProblemsTitle;

  /// No description provided for @packProblem.
  ///
  /// In en, this message translates to:
  /// **'{packId}: {issue}'**
  String packProblem(String packId, String issue);

  /// No description provided for @noDictionaryInstalled.
  ///
  /// In en, this message translates to:
  /// **'No dictionary is installed yet.'**
  String get noDictionaryInstalled;

  /// No description provided for @dictionaryFailed.
  ///
  /// In en, this message translates to:
  /// **'The dictionary could not be opened.'**
  String get dictionaryFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @pronunciationTitle.
  ///
  /// In en, this message translates to:
  /// **'Try pronunciation'**
  String get pronunciationTitle;

  /// No description provided for @playedRecording.
  ///
  /// In en, this message translates to:
  /// **'Played a recording'**
  String get playedRecording;

  /// No description provided for @playedDeviceVoice.
  ///
  /// In en, this message translates to:
  /// **'Played the device voice'**
  String get playedDeviceVoice;

  /// No description provided for @noVoice.
  ///
  /// In en, this message translates to:
  /// **'No voice for this language is installed on this device. You can add one in the system\'s text-to-speech settings.'**
  String get noVoice;

  /// No description provided for @pronunciationFailed.
  ///
  /// In en, this message translates to:
  /// **'Pronunciation is not available.'**
  String get pronunciationFailed;

  /// No description provided for @languagesButton.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get languagesButton;

  /// No description provided for @languagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Dictionary languages'**
  String get languagesTitle;

  /// No description provided for @languageName.
  ///
  /// In en, this message translates to:
  /// **'{code, select, en{English} vi{Vietnamese} de{German} zh{Chinese} other{{code}}}'**
  String languageName(String code);

  /// No description provided for @stateInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get stateInstalled;

  /// No description provided for @stateNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get stateNotInstalled;

  /// No description provided for @stateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {percent}%'**
  String stateDownloading(int percent);

  /// No description provided for @statePending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to download'**
  String get statePending;

  /// No description provided for @stateWaitingForWifi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi'**
  String get stateWaitingForWifi;

  /// No description provided for @stateNeedsConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Needs your confirmation in Google Play'**
  String get stateNeedsConfirmation;

  /// No description provided for @stateFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get stateFailed;

  /// No description provided for @stateUnknown.
  ///
  /// In en, this message translates to:
  /// **'Status unknown'**
  String get stateUnknown;

  /// No description provided for @install.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get install;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @audioLabel.
  ///
  /// In en, this message translates to:
  /// **'Recordings'**
  String get audioLabel;

  /// No description provided for @englishNeeded.
  ///
  /// In en, this message translates to:
  /// **'German and Chinese show Vietnamese meanings through English, so English is installed with them.'**
  String get englishNeeded;

  /// No description provided for @englishInUse.
  ///
  /// In en, this message translates to:
  /// **'English is needed by {languages}. Remove those first.'**
  String englishInUse(String languages);

  /// No description provided for @languagesNotManaged.
  ///
  /// In en, this message translates to:
  /// **'All languages are included in this version of the app.'**
  String get languagesNotManaged;

  /// No description provided for @repair.
  ///
  /// In en, this message translates to:
  /// **'Repair'**
  String get repair;

  /// No description provided for @repairStarted.
  ///
  /// In en, this message translates to:
  /// **'Downloading the affected files again…'**
  String get repairStarted;

  /// No description provided for @repairWindows.
  ///
  /// In en, this message translates to:
  /// **'Repair the app in Windows Settings: Apps, Installed apps, Quick Lookup Dictionary, Advanced options, Repair.'**
  String get repairWindows;

  /// No description provided for @stateNotInBuild.
  ///
  /// In en, this message translates to:
  /// **'Not included in this build'**
  String get stateNotInBuild;

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The download could not start. Check the connection and try again.'**
  String get downloadFailed;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search a word or phrase'**
  String get searchHint;

  /// No description provided for @allLanguages.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allLanguages;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No entries found.'**
  String get noResults;

  /// No description provided for @suggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get suggestions;

  /// No description provided for @baseFormOf.
  ///
  /// In en, this message translates to:
  /// **'base form of “{query}”'**
  String baseFormOf(String query);

  /// No description provided for @statusButton.
  ///
  /// In en, this message translates to:
  /// **'Dictionary status'**
  String get statusButton;

  /// No description provided for @pronounce.
  ///
  /// In en, this message translates to:
  /// **'Pronounce'**
  String get pronounce;

  /// No description provided for @formsTitle.
  ///
  /// In en, this message translates to:
  /// **'Forms'**
  String get formsTitle;

  /// No description provided for @translationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Translations'**
  String get translationsTitle;

  /// No description provided for @viaEnglish.
  ///
  /// In en, this message translates to:
  /// **'via English: {definition}'**
  String viaEnglish(String definition);

  /// No description provided for @examplesTitle.
  ///
  /// In en, this message translates to:
  /// **'Examples'**
  String get examplesTitle;

  /// No description provided for @lookUpWords.
  ///
  /// In en, this message translates to:
  /// **'Look up words in this sentence'**
  String get lookUpWords;

  /// No description provided for @tapAWord.
  ///
  /// In en, this message translates to:
  /// **'Tap a word or phrase to look it up.'**
  String get tapAWord;

  /// No description provided for @noEntryForWord.
  ///
  /// In en, this message translates to:
  /// **'No entry for “{word}”.'**
  String noEntryForWord(String word);

  /// No description provided for @moreSenses.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more meaning} other{{count} more meanings}}'**
  String moreSenses(int count);

  /// No description provided for @showDetails.
  ///
  /// In en, this message translates to:
  /// **'Show translations and examples'**
  String get showDetails;

  /// No description provided for @sourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source: {name} ({license})'**
  String sourceLabel(String name, String license);

  /// No description provided for @recordings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no recording} =1{1 recording} other{{count} recordings}}'**
  String recordings(int count);

  /// No description provided for @matchKind.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, multiword{phrase} exactLemma{word} inflectedForm{form of} separableVerb{separable verb} compoundPart{part of the compound} characterPart{character} other{}}'**
  String matchKind(String kind);

  /// No description provided for @entryNotFound.
  ///
  /// In en, this message translates to:
  /// **'This entry is not available in the installed packs.'**
  String get entryNotFound;

  /// No description provided for @otherEntriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Other entries'**
  String get otherEntriesTitle;

  /// No description provided for @picturesTitle.
  ///
  /// In en, this message translates to:
  /// **'Pictures'**
  String get picturesTitle;

  /// No description provided for @pictureCredit.
  ///
  /// In en, this message translates to:
  /// **'{credit} ({license})'**
  String pictureCredit(String credit, String license);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
