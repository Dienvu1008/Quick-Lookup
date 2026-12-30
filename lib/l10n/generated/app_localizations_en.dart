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
      'fr': 'French',
      'ja': 'Japanese',
      'ko': 'Korean',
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

  @override
  String get savedTitle => 'Saved words';

  @override
  String get historyTitle => 'History';

  @override
  String get wordsTab => 'Words';

  @override
  String get collectionsTab => 'Collections';

  @override
  String get noSavedItems =>
      'No saved words yet. Use the bookmark next to a meaning to save it.';

  @override
  String get saveSense => 'Save this meaning';

  @override
  String get unsaveSense => 'Remove from saved';

  @override
  String get savedSnack => 'Saved';

  @override
  String get removedSnack => 'Removed from saved';

  @override
  String get notAvailable =>
      'Not in the installed dictionaries. The text saved with it is shown.';

  @override
  String get openEntry => 'Open entry';

  @override
  String get noteLabel => 'Note';

  @override
  String get saveNote => 'Save note';

  @override
  String get noteSaved => 'Note saved';

  @override
  String get tagsTitle => 'Tags';

  @override
  String get addTag => 'Add a tag';

  @override
  String get newCollection => 'New collection';

  @override
  String get collectionName => 'Name';

  @override
  String get rename => 'Rename';

  @override
  String get delete => 'Delete';

  @override
  String get cancel => 'Cancel';

  @override
  String get create => 'Create';

  @override
  String get deleteItemConfirm =>
      'Delete this saved word? Its note, tags and collection memberships are deleted too.';

  @override
  String deleteCollectionConfirm(String name) {
    return 'Delete the collection “$name”? The words in it stay saved.';
  }

  @override
  String wordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words',
      one: '1 word',
      zero: 'no words',
    );
    return '$_temp0';
  }

  @override
  String get allTags => 'All';

  @override
  String get noCollections => 'No collections yet.';

  @override
  String get emptyCollection =>
      'This collection is empty. Add words from a saved word\'s page.';

  @override
  String get historyOn => 'Record lookups';

  @override
  String get historyOnHint =>
      'History stays on this device and is included in backups.';

  @override
  String get clearHistory => 'Clear history';

  @override
  String get clearHistoryConfirm => 'Delete all lookup history?';

  @override
  String get noHistory => 'No lookups recorded.';

  @override
  String get backupTitle => 'Backup';

  @override
  String get exportBackup => 'Export backup';

  @override
  String get restoreBackup => 'Restore backup';

  @override
  String get restoreConfirm =>
      'Restoring replaces all saved words, collections and history on this device with the backup. Continue?';

  @override
  String get restore => 'Restore';

  @override
  String exported(String words, int collections) {
    String _temp0 = intl.Intl.pluralLogic(
      collections,
      locale: localeName,
      other: '$collections collections',
      one: '1 collection',
    );
    return 'Backup saved: $words, $_temp0. The file is not encrypted; keep it somewhere private.';
  }

  @override
  String restored(String words, int collections) {
    String _temp0 = intl.Intl.pluralLogic(
      collections,
      locale: localeName,
      other: '$collections collections',
      one: '1 collection',
    );
    return 'Backup restored: $words, $_temp0.';
  }

  @override
  String get badBackup =>
      'This file is not a Quick Lookup backup, or it comes from a newer version of the app. Nothing was changed.';

  @override
  String get actionFailed => 'That did not work. Please try again.';

  @override
  String get moreActions => 'More';

  @override
  String popupNothingSelected(String hotkey) {
    return 'Select a word or phrase in any app, then press $hotkey.';
  }

  @override
  String get popupFromClipboard => 'From the clipboard';

  @override
  String get popupElevated =>
      'This window runs as administrator, so its selection cannot be read. The clipboard text is shown instead.';

  @override
  String get popupCopySkipped =>
      'Your clipboard holds something large, so the selection was not copied. The clipboard text is shown instead.';

  @override
  String get openInApp => 'Open in Quick Lookup';

  @override
  String get close => 'Close';

  @override
  String get searchInApp => 'Search in Quick Lookup';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get hotkeyTitle => 'Lookup hotkey';

  @override
  String get hotkeyKey => 'Key';

  @override
  String get apply => 'Apply';

  @override
  String hotkeyOk(String hotkey) {
    return '$hotkey is ready.';
  }

  @override
  String hotkeyInUse(String hotkey) {
    return '$hotkey is used by another app. Choose another combination.';
  }

  @override
  String get hotkeyInvalid => 'Choose Ctrl, Alt or Win together with a key.';

  @override
  String get captureTitle => 'Reading the selection';

  @override
  String get captureAuto => 'Automatic (recommended)';

  @override
  String get captureAutoHint =>
      'Reads the selection through Windows accessibility. If an app does not offer it, copies the selection and then puts your clipboard back.';

  @override
  String get captureUia => 'Accessibility only';

  @override
  String get captureUiaHint =>
      'Never touches the clipboard. Some apps do not offer their selection this way.';

  @override
  String get captureCopy => 'Copy only';

  @override
  String get captureCopyHint =>
      'Works in most apps. The copied text can appear in Windows clipboard history.';

  @override
  String get captureClipboard => 'Clipboard only';

  @override
  String get captureClipboardHint =>
      'Copy the text yourself, then press the hotkey.';

  @override
  String get keepInTray => 'Keep running in the notification area';

  @override
  String get keepInTrayHint =>
      'Closing the window keeps the hotkey working. Quit from the tray icon.';

  @override
  String get startAtSignIn => 'Start at sign-in';

  @override
  String get startAtSignInHint =>
      'Starts in the notification area when you sign in to Windows.';

  @override
  String get startupPackaged =>
      'Turn this on in Windows Settings, Apps, Startup.';

  @override
  String get trayOpen => 'Open Quick Lookup';

  @override
  String get trayClipboard => 'Look up the clipboard';

  @override
  String get trayQuit => 'Quit';

  @override
  String get nothingToLookUp => 'Nothing to look up.';

  @override
  String get creditsTitle => 'Credits and licenses';

  @override
  String get creditsDataStatement =>
      'The dictionary data comes from the sources below. The dictionary packs are licensed under CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/): you may copy, change and share the data under that license, with attribution. Recordings and pictures keep the licenses shown for them.';

  @override
  String creditKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'content': 'Dictionary and example sentences',
      'selection': 'Word selection and frequencies',
      'audio': 'Pronunciation recordings',
      'media': 'Pictures',
      'annotations': 'Emoji names',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String creditLicense(String license) {
    return 'License: $license';
  }

  @override
  String creditPacks(String packs) {
    return 'Packs: $packs';
  }

  @override
  String get licenseTexts => 'License texts and open-source software';

  @override
  String get appLicense =>
      'Quick Lookup is open-source software under the Apache License 2.0. Its code does not include the dictionary data.';

  @override
  String get noSources => 'No dictionary packs are open.';

  @override
  String get clearSearch => 'Clear';

  @override
  String get reviewTitle => 'Review';

  @override
  String get reviewDueTooltip => 'Review cards';

  @override
  String get reviewShowAnswer => 'Show answer';

  @override
  String get reviewAgain => 'Again';

  @override
  String get reviewHard => 'Hard';

  @override
  String get reviewGood => 'Good';

  @override
  String get reviewEasy => 'Easy';

  @override
  String reviewProgress(int done, int left) {
    return '$done reviewed, $left left';
  }

  @override
  String reviewWaiting(String time) {
    return 'The next card is due in $time.';
  }

  @override
  String get reviewFinish => 'Finish';

  @override
  String get reviewDoneTitle => 'Session complete';

  @override
  String reviewDoneSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You reviewed $count cards.',
      one: 'You reviewed 1 card.',
      zero: 'No cards were reviewed.',
    );
    return '$_temp0';
  }

  @override
  String reviewAgainCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards to repeat soon.',
      one: '1 card to repeat soon.',
      zero: '',
    );
    return '$_temp0';
  }

  @override
  String get reviewNoneDue => 'No cards are due. Come back later.';

  @override
  String get reviewNoCards =>
      'Add your saved words to the review deck to practice them.';

  @override
  String get reviewAddAll => 'Add all saved words';

  @override
  String reviewAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count words to your review deck.',
      one: 'Added 1 word to your review deck.',
      zero: 'All saved words are already in your review deck.',
    );
    return '$_temp0';
  }

  @override
  String get reviewAddItem => 'Add to review';

  @override
  String get reviewInDeck => 'In your review deck';

  @override
  String get reviewItemAdded => 'Added to your review deck.';

  @override
  String get reviewSaveFailed => 'The rating could not be saved. Try again.';

  @override
  String get reviewBackToSearch => 'Back to search';

  @override
  String get exportWordList => 'Export word list (CSV)';

  @override
  String wordListExported(String words) {
    return 'Exported $words.';
  }

  @override
  String get wordListEmpty => 'There are no saved words to export.';

  @override
  String get reviewKeysAnswer =>
      'Keyboard: Space shows the answer; 1 Again, 2 Hard, 3 Good, 4 Easy.';

  @override
  String get importWordList => 'Import word list (CSV)';

  @override
  String wordListImported(int added, int updated, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: '$added words added',
      one: '1 word added',
    );
    return '$_temp0, $updated already saved, $skipped not found in the installed dictionary.';
  }

  @override
  String get notAWordList =>
      'This file is not a Quick Lookup word list (it needs a sense_id column).';

  @override
  String reviewOf(String name) {
    return 'Review: $name';
  }

  @override
  String get readingTitle => 'Read';

  @override
  String get readingTooltip => 'Read a text';

  @override
  String get readingIntro =>
      'Paste or type a text, choose its language, then tap any word to see its meaning in its sentence, or open the Words tab to save the words you want to learn. The text stays on this device and is not saved; when lookup history is on, an opened word is kept there with its sentence.';

  @override
  String get readingHint => 'Text to read';

  @override
  String get readingStart => 'Read';

  @override
  String get readingPaste => 'Paste';

  @override
  String get readingEdit => 'Edit text';

  @override
  String readingCut(int count) {
    return 'Only the first $count characters are shown.';
  }

  @override
  String get reviewCollectionGone => 'This collection no longer exists.';

  @override
  String wordListIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'For $count words a tag, the note or a collection could not be saved.',
      one: 'For 1 word a tag, the note or a collection could not be saved.',
    );
    return '$_temp0';
  }

  @override
  String get readingTextTab => 'Text';

  @override
  String readingWordsTab(int count) {
    return 'Words ($count)';
  }

  @override
  String get readingTokenizeFailed =>
      'Some sentences could not be split into words; their words cannot be tapped.';

  @override
  String get readingNoWords => 'This text has no words to look up.';

  @override
  String get readingFilterHint => 'Filter the words';

  @override
  String get readingFilterAll => 'All';

  @override
  String get readingFilterNew => 'Not saved';

  @override
  String get readingFilterSaved => 'Saved';

  @override
  String get readingFilterNotFound => 'Not in the dictionary';

  @override
  String readingSaveSelected(int count) {
    return 'Save selected ($count)';
  }

  @override
  String readingSaveAllNew(int count) {
    return 'Save all not saved ($count)';
  }

  @override
  String get readingLooking => 'Looking up…';

  @override
  String get readingNotFound => 'Not in the installed dictionary';

  @override
  String get readingAlreadySaved => 'Already saved';

  @override
  String readingSaved(int saved, int already, int unavailable) {
    return 'Saved $saved, already saved $already, not available $unavailable.';
  }

  @override
  String get readingSaveTo => 'Save to';

  @override
  String get readingNoCollection => 'No collection';

  @override
  String get readingNewCollection => 'New collection…';

  @override
  String get statsTitle => 'Statistics';

  @override
  String get statsEmpty =>
      'Statistics start with your first review. Ratings made before this version are not counted.';

  @override
  String get statsToday => 'Today';

  @override
  String statsTodayCount(int done, int goal) {
    return '$done of $goal cards';
  }

  @override
  String get statsGoalMet => 'Daily goal reached.';

  @override
  String get statsGoalTitle => 'Daily goal';

  @override
  String get statsGoalSave => 'Save';

  @override
  String statsGoalInvalid(int max) {
    return 'Enter a number from 1 to $max.';
  }

  @override
  String get statsCurrentStreak => 'Current streak';

  @override
  String get statsLongestStreak => 'Longest streak';

  @override
  String get statsTotal => 'Cards reviewed';

  @override
  String get statsGoalDays => 'Days with the goal reached';

  @override
  String get statsAgainShare => 'Rated Again';

  @override
  String statsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get statsLast30Days => 'Last 30 days';

  @override
  String statsSince(String date) {
    return 'Counted since $date.';
  }

  @override
  String get statsCollections => 'Collections';

  @override
  String statsCollectionLine(int words, int cards, int due, int recent) {
    return '$words words, $cards cards, $due due, $recent reviewed in 7 days';
  }

  @override
  String statsDayBar(String date, int count) {
    return '$date: $count reviewed';
  }

  @override
  String get statsOpen => 'Statistics';

  @override
  String get ocrFromFile => 'Text from an image';

  @override
  String get ocrFromClipboard => 'Text from a copied image';

  @override
  String get ocrWorking => 'Recognizing the text on this device…';

  @override
  String get ocrCheckText =>
      'Text recognized from the image. Check and correct it before reading; recognition can miss letters and accents. The image is not saved.';

  @override
  String get ocrImageLabel => 'The image the text was recognized from';

  @override
  String get ocrClear => 'Remove the image and its text';

  @override
  String get ocrNoText => 'No text was found in the image.';

  @override
  String get ocrNoClipboardImage =>
      'The clipboard holds no image. Copy a picture or a screenshot (Win+Shift+S), then try again.';

  @override
  String ocrNoLanguage(String language) {
    return 'Windows has no text recognition for $language. Add the language in Settings, Time and language, Language and region, with its optical character recognition feature; the user\'s languages were used instead.';
  }

  @override
  String get ocrBadImage => 'This file is not an image that can be read.';

  @override
  String get ocrFailed => 'The text could not be recognized.';

  @override
  String get ocrNoEngine =>
      'Windows has no text recognition language installed. Add a language with its optical character recognition feature in Settings, Time and language, Language and region.';
}
