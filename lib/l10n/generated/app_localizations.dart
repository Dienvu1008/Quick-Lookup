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
  /// **'{code, select, en{English} vi{Vietnamese} de{German} zh{Chinese} fr{French} ja{Japanese} ko{Korean} other{{code}}}'**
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

  /// No description provided for @savedTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved words'**
  String get savedTitle;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @wordsTab.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get wordsTab;

  /// No description provided for @collectionsTab.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get collectionsTab;

  /// No description provided for @noSavedItems.
  ///
  /// In en, this message translates to:
  /// **'No saved words yet. Use the bookmark next to a meaning to save it.'**
  String get noSavedItems;

  /// No description provided for @saveSense.
  ///
  /// In en, this message translates to:
  /// **'Save this meaning'**
  String get saveSense;

  /// No description provided for @unsaveSense.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved'**
  String get unsaveSense;

  /// No description provided for @savedSnack.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedSnack;

  /// No description provided for @removedSnack.
  ///
  /// In en, this message translates to:
  /// **'Removed from saved'**
  String get removedSnack;

  /// No description provided for @notAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not in the installed dictionaries. The text saved with it is shown.'**
  String get notAvailable;

  /// No description provided for @openEntry.
  ///
  /// In en, this message translates to:
  /// **'Open entry'**
  String get openEntry;

  /// No description provided for @noteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteLabel;

  /// No description provided for @saveNote.
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get saveNote;

  /// No description provided for @noteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get noteSaved;

  /// No description provided for @tagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagsTitle;

  /// No description provided for @addTag.
  ///
  /// In en, this message translates to:
  /// **'Add a tag'**
  String get addTag;

  /// No description provided for @newCollection.
  ///
  /// In en, this message translates to:
  /// **'New collection'**
  String get newCollection;

  /// No description provided for @collectionName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get collectionName;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @deleteItemConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this saved word? Its note, tags and collection memberships are deleted too.'**
  String get deleteItemConfirm;

  /// No description provided for @deleteCollectionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete the collection “{name}”? The words in it stay saved.'**
  String deleteCollectionConfirm(String name);

  /// No description provided for @wordCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no words} =1{1 word} other{{count} words}}'**
  String wordCount(int count);

  /// No description provided for @allTags.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allTags;

  /// No description provided for @noCollections.
  ///
  /// In en, this message translates to:
  /// **'No collections yet.'**
  String get noCollections;

  /// No description provided for @emptyCollection.
  ///
  /// In en, this message translates to:
  /// **'This collection is empty. Add words from a saved word\'s page.'**
  String get emptyCollection;

  /// No description provided for @historyOn.
  ///
  /// In en, this message translates to:
  /// **'Record lookups'**
  String get historyOn;

  /// No description provided for @historyOnHint.
  ///
  /// In en, this message translates to:
  /// **'History stays on this device and is included in backups.'**
  String get historyOnHint;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get clearHistory;

  /// No description provided for @clearHistoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all lookup history?'**
  String get clearHistoryConfirm;

  /// No description provided for @noHistory.
  ///
  /// In en, this message translates to:
  /// **'No lookups recorded.'**
  String get noHistory;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupTitle;

  /// No description provided for @exportBackup.
  ///
  /// In en, this message translates to:
  /// **'Export backup'**
  String get exportBackup;

  /// No description provided for @restoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore backup'**
  String get restoreBackup;

  /// No description provided for @restoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restoring replaces all saved words, collections and history on this device with the backup. Continue?'**
  String get restoreConfirm;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @exported.
  ///
  /// In en, this message translates to:
  /// **'Backup saved: {words}, {collections, plural, =1{1 collection} other{{collections} collections}}. The file is not encrypted; keep it somewhere private.'**
  String exported(String words, int collections);

  /// No description provided for @restored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored: {words}, {collections, plural, =1{1 collection} other{{collections} collections}}.'**
  String restored(String words, int collections);

  /// No description provided for @badBackup.
  ///
  /// In en, this message translates to:
  /// **'This file is not a Quick Lookup backup, or it comes from a newer version of the app. Nothing was changed.'**
  String get badBackup;

  /// No description provided for @actionFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not work. Please try again.'**
  String get actionFailed;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreActions;

  /// No description provided for @popupNothingSelected.
  ///
  /// In en, this message translates to:
  /// **'Select a word or phrase in any app, then press {hotkey}.'**
  String popupNothingSelected(String hotkey);

  /// No description provided for @popupFromClipboard.
  ///
  /// In en, this message translates to:
  /// **'From the clipboard'**
  String get popupFromClipboard;

  /// No description provided for @popupElevated.
  ///
  /// In en, this message translates to:
  /// **'This window runs as administrator, so its selection cannot be read. The clipboard text is shown instead.'**
  String get popupElevated;

  /// No description provided for @popupCopySkipped.
  ///
  /// In en, this message translates to:
  /// **'Your clipboard holds something large, so the selection was not copied. The clipboard text is shown instead.'**
  String get popupCopySkipped;

  /// No description provided for @openInApp.
  ///
  /// In en, this message translates to:
  /// **'Open in Quick Lookup'**
  String get openInApp;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @searchInApp.
  ///
  /// In en, this message translates to:
  /// **'Search in Quick Lookup'**
  String get searchInApp;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @hotkeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Lookup hotkey'**
  String get hotkeyTitle;

  /// No description provided for @hotkeyKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get hotkeyKey;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @hotkeyOk.
  ///
  /// In en, this message translates to:
  /// **'{hotkey} is ready.'**
  String hotkeyOk(String hotkey);

  /// No description provided for @hotkeyInUse.
  ///
  /// In en, this message translates to:
  /// **'{hotkey} is used by another app. Choose another combination.'**
  String hotkeyInUse(String hotkey);

  /// No description provided for @hotkeyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose Ctrl, Alt or Win together with a key.'**
  String get hotkeyInvalid;

  /// No description provided for @captureTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading the selection'**
  String get captureTitle;

  /// No description provided for @captureAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic (recommended)'**
  String get captureAuto;

  /// No description provided for @captureAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Reads the selection through Windows accessibility. If an app does not offer it, copies the selection and then puts your clipboard back.'**
  String get captureAutoHint;

  /// No description provided for @captureUia.
  ///
  /// In en, this message translates to:
  /// **'Accessibility only'**
  String get captureUia;

  /// No description provided for @captureUiaHint.
  ///
  /// In en, this message translates to:
  /// **'Never touches the clipboard. Some apps do not offer their selection this way.'**
  String get captureUiaHint;

  /// No description provided for @captureCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy only'**
  String get captureCopy;

  /// No description provided for @captureCopyHint.
  ///
  /// In en, this message translates to:
  /// **'Works in most apps. The copied text can appear in Windows clipboard history.'**
  String get captureCopyHint;

  /// No description provided for @captureClipboard.
  ///
  /// In en, this message translates to:
  /// **'Clipboard only'**
  String get captureClipboard;

  /// No description provided for @captureClipboardHint.
  ///
  /// In en, this message translates to:
  /// **'Copy the text yourself, then press the hotkey.'**
  String get captureClipboardHint;

  /// No description provided for @keepInTray.
  ///
  /// In en, this message translates to:
  /// **'Keep running in the notification area'**
  String get keepInTray;

  /// No description provided for @keepInTrayHint.
  ///
  /// In en, this message translates to:
  /// **'Closing the window keeps the hotkey working. Quit from the tray icon.'**
  String get keepInTrayHint;

  /// No description provided for @startAtSignIn.
  ///
  /// In en, this message translates to:
  /// **'Start at sign-in'**
  String get startAtSignIn;

  /// No description provided for @startAtSignInHint.
  ///
  /// In en, this message translates to:
  /// **'Starts in the notification area when you sign in to Windows.'**
  String get startAtSignInHint;

  /// No description provided for @startupPackaged.
  ///
  /// In en, this message translates to:
  /// **'Turn this on in Windows Settings, Apps, Startup.'**
  String get startupPackaged;

  /// No description provided for @trayOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Quick Lookup'**
  String get trayOpen;

  /// No description provided for @trayClipboard.
  ///
  /// In en, this message translates to:
  /// **'Look up the clipboard'**
  String get trayClipboard;

  /// No description provided for @trayQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get trayQuit;

  /// No description provided for @nothingToLookUp.
  ///
  /// In en, this message translates to:
  /// **'Nothing to look up.'**
  String get nothingToLookUp;

  /// No description provided for @creditsTitle.
  ///
  /// In en, this message translates to:
  /// **'Credits and licenses'**
  String get creditsTitle;

  /// No description provided for @creditsDataStatement.
  ///
  /// In en, this message translates to:
  /// **'The dictionary data comes from the sources below. The dictionary packs are licensed under CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/): you may copy, change and share the data under that license, with attribution. Recordings and pictures keep the licenses shown for them.'**
  String get creditsDataStatement;

  /// No description provided for @creditKind.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, content{Dictionary and example sentences} selection{Word selection and frequencies} audio{Pronunciation recordings} media{Pictures} annotations{Emoji names} other{Other}}'**
  String creditKind(String kind);

  /// No description provided for @creditLicense.
  ///
  /// In en, this message translates to:
  /// **'License: {license}'**
  String creditLicense(String license);

  /// No description provided for @creditPacks.
  ///
  /// In en, this message translates to:
  /// **'Packs: {packs}'**
  String creditPacks(String packs);

  /// No description provided for @licenseTexts.
  ///
  /// In en, this message translates to:
  /// **'License texts and open-source software'**
  String get licenseTexts;

  /// No description provided for @appLicense.
  ///
  /// In en, this message translates to:
  /// **'Quick Lookup is open-source software under the Apache License 2.0. Its code does not include the dictionary data.'**
  String get appLicense;

  /// No description provided for @noSources.
  ///
  /// In en, this message translates to:
  /// **'No dictionary packs are open.'**
  String get noSources;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearSearch;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewTitle;

  /// No description provided for @reviewDueTooltip.
  ///
  /// In en, this message translates to:
  /// **'Review cards'**
  String get reviewDueTooltip;

  /// No description provided for @reviewShowAnswer.
  ///
  /// In en, this message translates to:
  /// **'Show answer'**
  String get reviewShowAnswer;

  /// No description provided for @reviewAgain.
  ///
  /// In en, this message translates to:
  /// **'Again'**
  String get reviewAgain;

  /// No description provided for @reviewHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get reviewHard;

  /// No description provided for @reviewGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get reviewGood;

  /// No description provided for @reviewEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get reviewEasy;

  /// No description provided for @reviewProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} reviewed, {left} left'**
  String reviewProgress(int done, int left);

  /// No description provided for @reviewWaiting.
  ///
  /// In en, this message translates to:
  /// **'The next card is due in {time}.'**
  String reviewWaiting(String time);

  /// No description provided for @reviewFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get reviewFinish;

  /// No description provided for @reviewDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Session complete'**
  String get reviewDoneTitle;

  /// No description provided for @reviewDoneSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No cards were reviewed.} =1{You reviewed 1 card.} other{You reviewed {count} cards.}}'**
  String reviewDoneSummary(int count);

  /// No description provided for @reviewAgainCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{} =1{1 card to repeat soon.} other{{count} cards to repeat soon.}}'**
  String reviewAgainCount(int count);

  /// No description provided for @reviewNoneDue.
  ///
  /// In en, this message translates to:
  /// **'No cards are due. Come back later.'**
  String get reviewNoneDue;

  /// No description provided for @reviewNoCards.
  ///
  /// In en, this message translates to:
  /// **'Add your saved words to the review deck to practice them.'**
  String get reviewNoCards;

  /// No description provided for @reviewAddAll.
  ///
  /// In en, this message translates to:
  /// **'Add all saved words'**
  String get reviewAddAll;

  /// No description provided for @reviewAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{All saved words are already in your review deck.} =1{Added 1 word to your review deck.} other{Added {count} words to your review deck.}}'**
  String reviewAdded(int count);

  /// No description provided for @reviewAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add to review'**
  String get reviewAddItem;

  /// No description provided for @reviewInDeck.
  ///
  /// In en, this message translates to:
  /// **'In your review deck'**
  String get reviewInDeck;

  /// No description provided for @reviewItemAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to your review deck.'**
  String get reviewItemAdded;

  /// No description provided for @reviewSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The rating could not be saved. Try again.'**
  String get reviewSaveFailed;

  /// No description provided for @reviewBackToSearch.
  ///
  /// In en, this message translates to:
  /// **'Back to search'**
  String get reviewBackToSearch;

  /// No description provided for @exportWordList.
  ///
  /// In en, this message translates to:
  /// **'Export word list (CSV)'**
  String get exportWordList;

  /// No description provided for @wordListExported.
  ///
  /// In en, this message translates to:
  /// **'Exported {words}.'**
  String wordListExported(String words);

  /// No description provided for @wordListEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no saved words to export.'**
  String get wordListEmpty;

  /// No description provided for @reviewKeysAnswer.
  ///
  /// In en, this message translates to:
  /// **'Keyboard: Space shows the answer; 1 Again, 2 Hard, 3 Good, 4 Easy.'**
  String get reviewKeysAnswer;

  /// No description provided for @importWordList.
  ///
  /// In en, this message translates to:
  /// **'Import word list (CSV)'**
  String get importWordList;

  /// No description provided for @wordListImported.
  ///
  /// In en, this message translates to:
  /// **'{added, plural, =1{1 word added} other{{added} words added}}, {updated} already saved, {skipped} not found in the installed dictionary.'**
  String wordListImported(int added, int updated, int skipped);

  /// No description provided for @notAWordList.
  ///
  /// In en, this message translates to:
  /// **'This file is not a Quick Lookup word list (it needs a sense_id column).'**
  String get notAWordList;

  /// No description provided for @reviewOf.
  ///
  /// In en, this message translates to:
  /// **'Review: {name}'**
  String reviewOf(String name);

  /// No description provided for @readingTitle.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get readingTitle;

  /// No description provided for @readingTooltip.
  ///
  /// In en, this message translates to:
  /// **'Read a text'**
  String get readingTooltip;

  /// No description provided for @readingIntro.
  ///
  /// In en, this message translates to:
  /// **'Paste or type a text, choose its language, then tap any word to see its meaning in its sentence, or open the Words tab to save the words you want to learn. The text stays on this device and is not saved; when lookup history is on, an opened word is kept there with its sentence.'**
  String get readingIntro;

  /// No description provided for @readingHint.
  ///
  /// In en, this message translates to:
  /// **'Text to read'**
  String get readingHint;

  /// No description provided for @readingStart.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get readingStart;

  /// No description provided for @readingPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get readingPaste;

  /// No description provided for @readingEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit text'**
  String get readingEdit;

  /// No description provided for @readingCut.
  ///
  /// In en, this message translates to:
  /// **'Only the first {count} characters are shown.'**
  String readingCut(int count);

  /// No description provided for @reviewCollectionGone.
  ///
  /// In en, this message translates to:
  /// **'This collection no longer exists.'**
  String get reviewCollectionGone;

  /// No description provided for @wordListIncomplete.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{For 1 word a tag, the note or a collection could not be saved.} other{For {count} words a tag, the note or a collection could not be saved.}}'**
  String wordListIncomplete(int count);

  /// No description provided for @readingTextTab.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get readingTextTab;

  /// No description provided for @readingWordsTab.
  ///
  /// In en, this message translates to:
  /// **'Words ({count})'**
  String readingWordsTab(int count);

  /// No description provided for @readingTokenizeFailed.
  ///
  /// In en, this message translates to:
  /// **'Some sentences could not be split into words; their words cannot be tapped.'**
  String get readingTokenizeFailed;

  /// No description provided for @readingNoWords.
  ///
  /// In en, this message translates to:
  /// **'This text has no words to look up.'**
  String get readingNoWords;

  /// No description provided for @readingFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Filter the words'**
  String get readingFilterHint;

  /// No description provided for @readingFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get readingFilterAll;

  /// No description provided for @readingFilterNew.
  ///
  /// In en, this message translates to:
  /// **'Not saved'**
  String get readingFilterNew;

  /// No description provided for @readingFilterSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get readingFilterSaved;

  /// No description provided for @readingFilterNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not in the dictionary'**
  String get readingFilterNotFound;

  /// No description provided for @readingSaveSelected.
  ///
  /// In en, this message translates to:
  /// **'Save selected ({count})'**
  String readingSaveSelected(int count);

  /// No description provided for @readingSaveAllNew.
  ///
  /// In en, this message translates to:
  /// **'Save all not saved ({count})'**
  String readingSaveAllNew(int count);

  /// No description provided for @readingLooking.
  ///
  /// In en, this message translates to:
  /// **'Looking up…'**
  String get readingLooking;

  /// No description provided for @readingNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not in the installed dictionary'**
  String get readingNotFound;

  /// No description provided for @readingAlreadySaved.
  ///
  /// In en, this message translates to:
  /// **'Already saved'**
  String get readingAlreadySaved;

  /// No description provided for @readingSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {saved}, already saved {already}, not available {unavailable}.'**
  String readingSaved(int saved, int already, int unavailable);

  /// No description provided for @readingSaveTo.
  ///
  /// In en, this message translates to:
  /// **'Save to'**
  String get readingSaveTo;

  /// No description provided for @readingNoCollection.
  ///
  /// In en, this message translates to:
  /// **'No collection'**
  String get readingNoCollection;

  /// No description provided for @readingNewCollection.
  ///
  /// In en, this message translates to:
  /// **'New collection…'**
  String get readingNewCollection;

  /// No description provided for @statsTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statsTitle;

  /// No description provided for @statsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Statistics start with your first review. Ratings made before this version are not counted.'**
  String get statsEmpty;

  /// No description provided for @statsToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get statsToday;

  /// No description provided for @statsTodayCount.
  ///
  /// In en, this message translates to:
  /// **'{done} of {goal} cards'**
  String statsTodayCount(int done, int goal);

  /// No description provided for @statsGoalMet.
  ///
  /// In en, this message translates to:
  /// **'Daily goal reached.'**
  String get statsGoalMet;

  /// No description provided for @statsGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get statsGoalTitle;

  /// No description provided for @statsGoalSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get statsGoalSave;

  /// No description provided for @statsGoalInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 1 to {max}.'**
  String statsGoalInvalid(int max);

  /// No description provided for @statsCurrentStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get statsCurrentStreak;

  /// No description provided for @statsLongestStreak.
  ///
  /// In en, this message translates to:
  /// **'Longest streak'**
  String get statsLongestStreak;

  /// No description provided for @statsTotal.
  ///
  /// In en, this message translates to:
  /// **'Cards reviewed'**
  String get statsTotal;

  /// No description provided for @statsGoalDays.
  ///
  /// In en, this message translates to:
  /// **'Days with the goal reached'**
  String get statsGoalDays;

  /// No description provided for @statsAgainShare.
  ///
  /// In en, this message translates to:
  /// **'Rated Again'**
  String get statsAgainShare;

  /// No description provided for @statsDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String statsDays(int count);

  /// No description provided for @statsLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get statsLast30Days;

  /// No description provided for @statsSince.
  ///
  /// In en, this message translates to:
  /// **'Counted since {date}.'**
  String statsSince(String date);

  /// No description provided for @statsCollections.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get statsCollections;

  /// No description provided for @statsCollectionLine.
  ///
  /// In en, this message translates to:
  /// **'{words} words, {cards} cards, {due} due, {recent} reviewed in 7 days'**
  String statsCollectionLine(int words, int cards, int due, int recent);

  /// No description provided for @statsDayBar.
  ///
  /// In en, this message translates to:
  /// **'{date}: {count} reviewed'**
  String statsDayBar(String date, int count);

  /// No description provided for @statsOpen.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statsOpen;

  /// No description provided for @ocrFromFile.
  ///
  /// In en, this message translates to:
  /// **'Text from an image'**
  String get ocrFromFile;

  /// No description provided for @ocrFromClipboard.
  ///
  /// In en, this message translates to:
  /// **'Text from a copied image'**
  String get ocrFromClipboard;

  /// No description provided for @ocrWorking.
  ///
  /// In en, this message translates to:
  /// **'Recognizing the text on this device…'**
  String get ocrWorking;

  /// No description provided for @ocrCheckText.
  ///
  /// In en, this message translates to:
  /// **'Text recognized from the image. Check and correct it before reading; recognition can miss letters and accents. The image is not saved.'**
  String get ocrCheckText;

  /// No description provided for @ocrImageLabel.
  ///
  /// In en, this message translates to:
  /// **'The image the text was recognized from'**
  String get ocrImageLabel;

  /// No description provided for @ocrClear.
  ///
  /// In en, this message translates to:
  /// **'Remove the image and its text'**
  String get ocrClear;

  /// No description provided for @ocrNoText.
  ///
  /// In en, this message translates to:
  /// **'No text was found in the image.'**
  String get ocrNoText;

  /// No description provided for @ocrNoClipboardImage.
  ///
  /// In en, this message translates to:
  /// **'The clipboard holds no image. Copy a picture or a screenshot (Win+Shift+S), then try again.'**
  String get ocrNoClipboardImage;

  /// No description provided for @ocrNoLanguage.
  ///
  /// In en, this message translates to:
  /// **'Windows has no text recognition for {language}. Add the language in Settings, Time and language, Language and region, with its optical character recognition feature; the user\'s languages were used instead.'**
  String ocrNoLanguage(String language);

  /// No description provided for @ocrBadImage.
  ///
  /// In en, this message translates to:
  /// **'This file is not an image that can be read.'**
  String get ocrBadImage;

  /// No description provided for @ocrFailed.
  ///
  /// In en, this message translates to:
  /// **'The text could not be recognized.'**
  String get ocrFailed;

  /// No description provided for @ocrNoEngine.
  ///
  /// In en, this message translates to:
  /// **'Windows has no text recognition language installed. Add a language with its optical character recognition feature in Settings, Time and language, Language and region.'**
  String get ocrNoEngine;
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
