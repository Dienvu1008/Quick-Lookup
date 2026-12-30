// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'Quick Lookup';

  @override
  String get preparingDictionary => 'Đang chuẩn bị từ điển…';

  @override
  String get preparingHint =>
      'Lần khởi động đầu tiên sau khi cập nhật sẽ kiểm tra mọi tệp từ điển một lần. Việc này có thể mất tới một phút.';

  @override
  String dictionaryReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gói từ điển đã sẵn sàng',
    );
    return '$_temp0';
  }

  @override
  String languagesLabel(String languages) {
    return 'Ngôn ngữ: $languages';
  }

  @override
  String get packProblemsTitle => 'Một số tệp từ điển không dùng được';

  @override
  String packProblem(String packId, String issue) {
    return '$packId: $issue';
  }

  @override
  String get noDictionaryInstalled => 'Chưa có từ điển nào được cài.';

  @override
  String get dictionaryFailed => 'Không mở được từ điển.';

  @override
  String get retry => 'Thử lại';

  @override
  String get pronunciationTitle => 'Thử phát âm';

  @override
  String get playedRecording => 'Đã phát bản ghi âm';

  @override
  String get playedDeviceVoice => 'Đã phát bằng giọng đọc của máy';

  @override
  String get noVoice =>
      'Máy chưa có giọng đọc cho ngôn ngữ này. Bạn có thể thêm trong phần cài đặt chuyển văn bản thành giọng nói của hệ thống.';

  @override
  String get pronunciationFailed => 'Không phát âm được.';

  @override
  String get languagesButton => 'Ngôn ngữ';

  @override
  String get languagesTitle => 'Ngôn ngữ từ điển';

  @override
  String languageName(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'en': 'Tiếng Anh',
      'vi': 'Tiếng Việt',
      'de': 'Tiếng Đức',
      'zh': 'Tiếng Trung',
      'fr': 'Tiếng Pháp',
      'ja': 'Tiếng Nhật',
      'ko': 'Tiếng Hàn',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get stateInstalled => 'Đã cài';

  @override
  String get stateNotInstalled => 'Chưa cài';

  @override
  String stateDownloading(int percent) {
    return 'Đang tải $percent%';
  }

  @override
  String get statePending => 'Đang chờ tải';

  @override
  String get stateWaitingForWifi => 'Đang chờ Wi-Fi';

  @override
  String get stateNeedsConfirmation => 'Cần bạn xác nhận trong Google Play';

  @override
  String get stateFailed => 'Tải không thành công';

  @override
  String get stateUnknown => 'Chưa rõ trạng thái';

  @override
  String get install => 'Cài';

  @override
  String get remove => 'Gỡ';

  @override
  String get audioLabel => 'Bản ghi âm';

  @override
  String get englishNeeded =>
      'Tiếng Đức và tiếng Trung hiển thị nghĩa tiếng Việt thông qua tiếng Anh, nên tiếng Anh được cài kèm.';

  @override
  String englishInUse(String languages) {
    return '$languages đang cần tiếng Anh. Hãy gỡ các ngôn ngữ đó trước.';
  }

  @override
  String get languagesNotManaged => 'Phiên bản này đã có sẵn tất cả ngôn ngữ.';

  @override
  String get repair => 'Sửa lỗi';

  @override
  String get repairStarted => 'Đang tải lại các tệp bị lỗi…';

  @override
  String get repairWindows =>
      'Hãy sửa ứng dụng trong Cài đặt Windows: Ứng dụng, Ứng dụng đã cài, Quick Lookup Dictionary, Tùy chọn nâng cao, Sửa chữa.';

  @override
  String get stateNotInBuild => 'Không có trong bản này';

  @override
  String get downloadFailed =>
      'Không bắt đầu tải được. Hãy kiểm tra kết nối rồi thử lại.';

  @override
  String get searchHint => 'Tìm một từ hoặc cụm từ';

  @override
  String get allLanguages => 'Tất cả';

  @override
  String get noResults => 'Không tìm thấy mục từ nào.';

  @override
  String get suggestions => 'Gợi ý';

  @override
  String baseFormOf(String query) {
    return 'dạng gốc của “$query”';
  }

  @override
  String get statusButton => 'Trạng thái từ điển';

  @override
  String get pronounce => 'Phát âm';

  @override
  String get formsTitle => 'Các dạng';

  @override
  String get translationsTitle => 'Bản dịch';

  @override
  String viaEnglish(String definition) {
    return 'qua tiếng Anh: $definition';
  }

  @override
  String get examplesTitle => 'Ví dụ';

  @override
  String get lookUpWords => 'Tra các từ trong câu này';

  @override
  String get tapAWord => 'Chạm vào một từ hoặc cụm từ để tra.';

  @override
  String noEntryForWord(String word) {
    return 'Không có mục từ cho “$word”.';
  }

  @override
  String moreSenses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'thêm $count nghĩa',
    );
    return '$_temp0';
  }

  @override
  String get showDetails => 'Hiện bản dịch và ví dụ';

  @override
  String sourceLabel(String name, String license) {
    return 'Nguồn: $name ($license)';
  }

  @override
  String recordings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bản ghi âm',
      zero: 'chưa có bản ghi âm',
    );
    return '$_temp0';
  }

  @override
  String matchKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'multiword': 'cụm từ',
      'exactLemma': 'từ',
      'inflectedForm': 'dạng của',
      'separableVerb': 'động từ tách',
      'compoundPart': 'thành phần của từ ghép',
      'characterPart': 'chữ',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get entryNotFound => 'Mục từ này không có trong các gói đã cài.';

  @override
  String get otherEntriesTitle => 'Mục từ khác';

  @override
  String get picturesTitle => 'Hình minh hoạ';

  @override
  String pictureCredit(String credit, String license) {
    return '$credit ($license)';
  }

  @override
  String get savedTitle => 'Từ đã lưu';

  @override
  String get historyTitle => 'Lịch sử tra cứu';

  @override
  String get wordsTab => 'Từ';

  @override
  String get collectionsTab => 'Bộ sưu tập';

  @override
  String get noSavedItems =>
      'Chưa có từ nào được lưu. Bấm biểu tượng dấu trang cạnh một nghĩa để lưu.';

  @override
  String get saveSense => 'Lưu nghĩa này';

  @override
  String get unsaveSense => 'Bỏ lưu';

  @override
  String get savedSnack => 'Đã lưu';

  @override
  String get removedSnack => 'Đã bỏ lưu';

  @override
  String get notAvailable =>
      'Không có trong các từ điển đã cài. Đang hiện nội dung đã lưu lúc đó.';

  @override
  String get openEntry => 'Mở mục từ';

  @override
  String get noteLabel => 'Ghi chú';

  @override
  String get saveNote => 'Lưu ghi chú';

  @override
  String get noteSaved => 'Đã lưu ghi chú';

  @override
  String get tagsTitle => 'Nhãn';

  @override
  String get addTag => 'Thêm nhãn';

  @override
  String get newCollection => 'Bộ sưu tập mới';

  @override
  String get collectionName => 'Tên';

  @override
  String get rename => 'Đổi tên';

  @override
  String get delete => 'Xoá';

  @override
  String get cancel => 'Huỷ';

  @override
  String get create => 'Tạo';

  @override
  String get deleteItemConfirm =>
      'Xoá từ đã lưu này? Ghi chú và nhãn của từ cũng bị xoá, và từ được gỡ khỏi mọi bộ sưu tập.';

  @override
  String deleteCollectionConfirm(String name) {
    return 'Xoá bộ sưu tập “$name”? Các từ trong đó vẫn được lưu.';
  }

  @override
  String wordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count từ',
      zero: 'không có từ nào',
    );
    return '$_temp0';
  }

  @override
  String get allTags => 'Tất cả';

  @override
  String get noCollections => 'Chưa có bộ sưu tập nào.';

  @override
  String get emptyCollection =>
      'Bộ sưu tập này trống. Thêm từ ở trang của một từ đã lưu.';

  @override
  String get historyOn => 'Ghi lại các lần tra';

  @override
  String get historyOnHint =>
      'Lịch sử chỉ lưu trên thiết bị này và có trong bản sao lưu.';

  @override
  String get clearHistory => 'Xoá lịch sử';

  @override
  String get clearHistoryConfirm => 'Xoá toàn bộ lịch sử tra cứu?';

  @override
  String get noHistory => 'Chưa có lần tra nào được ghi lại.';

  @override
  String get backupTitle => 'Sao lưu';

  @override
  String get exportBackup => 'Xuất bản sao lưu';

  @override
  String get restoreBackup => 'Khôi phục bản sao lưu';

  @override
  String get restoreConfirm =>
      'Khôi phục sẽ thay toàn bộ từ đã lưu, bộ sưu tập và lịch sử trên thiết bị này bằng bản sao lưu. Tiếp tục?';

  @override
  String get restore => 'Khôi phục';

  @override
  String exported(String words, int collections) {
    return 'Đã lưu bản sao lưu: $words, $collections bộ sưu tập. Tệp không được mã hoá, hãy cất ở nơi riêng tư.';
  }

  @override
  String restored(String words, int collections) {
    return 'Đã khôi phục: $words, $collections bộ sưu tập.';
  }

  @override
  String get badBackup =>
      'Tệp này không phải bản sao lưu của Quick Lookup, hoặc đến từ phiên bản mới hơn của ứng dụng. Không có gì bị thay đổi.';

  @override
  String get actionFailed => 'Thao tác không thành công. Vui lòng thử lại.';

  @override
  String get moreActions => 'Thêm';

  @override
  String popupNothingSelected(String hotkey) {
    return 'Chọn một từ hoặc cụm từ trong bất kỳ ứng dụng nào, rồi bấm $hotkey.';
  }

  @override
  String get popupFromClipboard => 'Từ bộ nhớ tạm';

  @override
  String get popupElevated =>
      'Cửa sổ này chạy với quyền quản trị nên không đọc được phần đang chọn. Đang hiện nội dung bộ nhớ tạm.';

  @override
  String get popupCopySkipped =>
      'Bộ nhớ tạm đang chứa dữ liệu lớn nên phần đang chọn không được sao chép. Đang hiện nội dung bộ nhớ tạm.';

  @override
  String get openInApp => 'Mở trong Quick Lookup';

  @override
  String get close => 'Đóng';

  @override
  String get searchInApp => 'Tìm trong Quick Lookup';

  @override
  String get settingsTitle => 'Cài đặt';

  @override
  String get hotkeyTitle => 'Phím tắt tra từ';

  @override
  String get hotkeyKey => 'Phím';

  @override
  String get apply => 'Áp dụng';

  @override
  String hotkeyOk(String hotkey) {
    return '$hotkey đã sẵn sàng.';
  }

  @override
  String hotkeyInUse(String hotkey) {
    return '$hotkey đang được ứng dụng khác dùng. Hãy chọn tổ hợp khác.';
  }

  @override
  String get hotkeyInvalid => 'Chọn Ctrl, Alt hoặc Win cùng với một phím.';

  @override
  String get captureTitle => 'Cách đọc phần đang chọn';

  @override
  String get captureAuto => 'Tự động (khuyên dùng)';

  @override
  String get captureAutoHint =>
      'Đọc phần đang chọn qua tính năng trợ năng của Windows. Nếu ứng dụng không hỗ trợ, sẽ sao chép phần đang chọn rồi trả lại nội dung bộ nhớ tạm của bạn.';

  @override
  String get captureUia => 'Chỉ dùng trợ năng';

  @override
  String get captureUiaHint =>
      'Không bao giờ dùng bộ nhớ tạm. Một số ứng dụng không cho đọc phần đang chọn theo cách này.';

  @override
  String get captureCopy => 'Chỉ sao chép';

  @override
  String get captureCopyHint =>
      'Chạy được với hầu hết ứng dụng. Nội dung đã sao chép có thể xuất hiện trong lịch sử bộ nhớ tạm của Windows.';

  @override
  String get captureClipboard => 'Chỉ dùng bộ nhớ tạm';

  @override
  String get captureClipboardHint => 'Tự sao chép văn bản, rồi bấm phím tắt.';

  @override
  String get keepInTray => 'Tiếp tục chạy ở khay hệ thống';

  @override
  String get keepInTrayHint =>
      'Đóng cửa sổ thì phím tắt vẫn hoạt động. Thoát từ biểu tượng ở khay hệ thống.';

  @override
  String get startAtSignIn => 'Khởi động khi đăng nhập';

  @override
  String get startAtSignInHint =>
      'Chạy ở khay hệ thống khi bạn đăng nhập Windows.';

  @override
  String get startupPackaged =>
      'Bật trong Cài đặt Windows, Ứng dụng, Khởi động.';

  @override
  String get trayOpen => 'Mở Quick Lookup';

  @override
  String get trayClipboard => 'Tra nội dung bộ nhớ tạm';

  @override
  String get trayQuit => 'Thoát';

  @override
  String get nothingToLookUp => 'Không có gì để tra.';

  @override
  String get creditsTitle => 'Nguồn dữ liệu và giấy phép';

  @override
  String get creditsDataStatement =>
      'Dữ liệu từ điển lấy từ các nguồn dưới đây. Các gói từ điển được cấp phép CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/): bạn được sao chép, sửa đổi và chia sẻ dữ liệu theo giấy phép đó, kèm ghi nguồn. Bản ghi âm và hình ảnh giữ giấy phép ghi bên cạnh.';

  @override
  String creditKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'content': 'Từ điển và câu ví dụ',
      'selection': 'Chọn từ và tần suất',
      'audio': 'Bản ghi âm phát âm',
      'media': 'Hình ảnh',
      'annotations': 'Tên emoji',
      'other': 'Khác',
    });
    return '$_temp0';
  }

  @override
  String creditLicense(String license) {
    return 'Giấy phép: $license';
  }

  @override
  String creditPacks(String packs) {
    return 'Gói: $packs';
  }

  @override
  String get licenseTexts => 'Văn bản giấy phép và phần mềm nguồn mở';

  @override
  String get appLicense =>
      'Quick Lookup là phần mềm nguồn mở theo Giấy phép Apache 2.0. Mã nguồn không bao gồm dữ liệu từ điển.';

  @override
  String get noSources => 'Chưa mở gói từ điển nào.';

  @override
  String get clearSearch => 'Xoá nội dung';

  @override
  String get reviewTitle => 'Ôn tập';

  @override
  String get reviewDueTooltip => 'Ôn thẻ';

  @override
  String get reviewShowAnswer => 'Hiện đáp án';

  @override
  String get reviewAgain => 'Quên';

  @override
  String get reviewHard => 'Khó';

  @override
  String get reviewGood => 'Tốt';

  @override
  String get reviewEasy => 'Dễ';

  @override
  String reviewProgress(int done, int left) {
    return 'Đã ôn $done, còn $left';
  }

  @override
  String reviewWaiting(String time) {
    return 'Thẻ tiếp theo đến hạn sau $time.';
  }

  @override
  String get reviewFinish => 'Kết thúc';

  @override
  String get reviewDoneTitle => 'Đã xong phiên ôn tập';

  @override
  String reviewDoneSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bạn đã ôn $count thẻ.',
      zero: 'Chưa ôn thẻ nào.',
    );
    return '$_temp0';
  }

  @override
  String reviewAgainCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count thẻ cần ôn lại sớm.',
      zero: '',
    );
    return '$_temp0';
  }

  @override
  String get reviewNoneDue => 'Chưa có thẻ nào đến hạn. Hãy quay lại sau.';

  @override
  String get reviewNoCards => 'Thêm các từ đã lưu vào bộ ôn tập để luyện tập.';

  @override
  String get reviewAddAll => 'Thêm tất cả từ đã lưu';

  @override
  String reviewAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã thêm $count từ vào bộ ôn tập.',
      zero: 'Tất cả từ đã lưu đã có trong bộ ôn tập.',
    );
    return '$_temp0';
  }

  @override
  String get reviewAddItem => 'Thêm vào ôn tập';

  @override
  String get reviewInDeck => 'Đã có trong bộ ôn tập';

  @override
  String get reviewItemAdded => 'Đã thêm vào bộ ôn tập.';

  @override
  String get reviewSaveFailed => 'Không lưu được đánh giá. Hãy thử lại.';

  @override
  String get reviewBackToSearch => 'Về trang tìm kiếm';

  @override
  String get exportWordList => 'Xuất danh sách từ (CSV)';

  @override
  String wordListExported(String words) {
    return 'Đã xuất $words.';
  }

  @override
  String get wordListEmpty => 'Chưa có từ đã lưu để xuất.';

  @override
  String get reviewKeysAnswer =>
      'Bàn phím: Space hiện đáp án; 1 Quên, 2 Khó, 3 Tốt, 4 Dễ.';

  @override
  String get importWordList => 'Nhập danh sách từ (CSV)';

  @override
  String wordListImported(int added, int updated, int skipped) {
    return 'Đã thêm $added từ, $updated từ đã có, $skipped từ không có trong từ điển đã cài.';
  }

  @override
  String get notAWordList =>
      'Tệp này không phải danh sách từ của Quick Lookup (cần cột sense_id).';

  @override
  String reviewOf(String name) {
    return 'Ôn tập: $name';
  }

  @override
  String get readingTitle => 'Đọc';

  @override
  String get readingTooltip => 'Đọc một đoạn văn';

  @override
  String get readingIntro =>
      'Dán hoặc gõ một đoạn văn, chọn ngôn ngữ, rồi chạm vào từ bất kỳ để xem nghĩa trong câu, hoặc mở thẻ Từ để lưu những từ muốn học. Đoạn văn chỉ ở trên thiết bị này và không được lưu; khi lịch sử tra cứu đang bật, từ được mở sẽ được lưu vào lịch sử cùng câu chứa nó.';

  @override
  String get readingHint => 'Đoạn văn cần đọc';

  @override
  String get readingStart => 'Đọc';

  @override
  String get readingPaste => 'Dán';

  @override
  String get readingEdit => 'Sửa đoạn văn';

  @override
  String readingCut(int count) {
    return 'Chỉ hiện $count ký tự đầu tiên.';
  }

  @override
  String get reviewCollectionGone => 'Bộ sưu tập này không còn nữa.';

  @override
  String wordListIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Với $count từ, không lưu được nhãn, ghi chú hoặc bộ sưu tập.',
    );
    return '$_temp0';
  }

  @override
  String get readingTextTab => 'Văn bản';

  @override
  String readingWordsTab(int count) {
    return 'Từ ($count)';
  }

  @override
  String get readingTokenizeFailed =>
      'Một số câu không tách được thành từ; không chạm được vào các từ đó.';

  @override
  String get readingNoWords => 'Đoạn văn này không có từ nào để tra.';

  @override
  String get readingFilterHint => 'Lọc danh sách từ';

  @override
  String get readingFilterAll => 'Tất cả';

  @override
  String get readingFilterNew => 'Chưa lưu';

  @override
  String get readingFilterSaved => 'Đã lưu';

  @override
  String get readingFilterNotFound => 'Không có trong từ điển';

  @override
  String readingSaveSelected(int count) {
    return 'Lưu các từ đã chọn ($count)';
  }

  @override
  String readingSaveAllNew(int count) {
    return 'Lưu tất cả từ chưa lưu ($count)';
  }

  @override
  String get readingLooking => 'Đang tra…';

  @override
  String get readingNotFound => 'Không có trong từ điển đã cài';

  @override
  String get readingAlreadySaved => 'Đã lưu';

  @override
  String readingSaved(int saved, int already, int unavailable) {
    return 'Đã lưu $saved, đã có $already, không lưu được $unavailable.';
  }

  @override
  String get readingSaveTo => 'Lưu vào';

  @override
  String get readingNoCollection => 'Không vào bộ sưu tập nào';

  @override
  String get readingNewCollection => 'Bộ sưu tập mới…';

  @override
  String get statsTitle => 'Thống kê';

  @override
  String get statsEmpty =>
      'Thống kê bắt đầu từ lần ôn đầu tiên. Các lần ôn trước phiên bản này không được tính.';

  @override
  String get statsToday => 'Hôm nay';

  @override
  String statsTodayCount(int done, int goal) {
    return '$done / $goal thẻ';
  }

  @override
  String get statsGoalMet => 'Đã đạt mục tiêu hôm nay.';

  @override
  String get statsGoalTitle => 'Mục tiêu mỗi ngày';

  @override
  String get statsGoalSave => 'Lưu';

  @override
  String statsGoalInvalid(int max) {
    return 'Hãy nhập một số từ 1 đến $max.';
  }

  @override
  String get statsCurrentStreak => 'Chuỗi hiện tại';

  @override
  String get statsLongestStreak => 'Chuỗi dài nhất';

  @override
  String get statsTotal => 'Số thẻ đã ôn';

  @override
  String get statsGoalDays => 'Số ngày đạt mục tiêu';

  @override
  String get statsAgainShare => 'Tỉ lệ chọn Quên';

  @override
  String statsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ngày',
    );
    return '$_temp0';
  }

  @override
  String get statsLast30Days => '30 ngày qua';

  @override
  String statsSince(String date) {
    return 'Tính từ $date.';
  }

  @override
  String get statsCollections => 'Bộ sưu tập';

  @override
  String statsCollectionLine(int words, int cards, int due, int recent) {
    return '$words từ, $cards thẻ, $due đến hạn, $recent lần ôn trong 7 ngày';
  }

  @override
  String statsDayBar(String date, int count) {
    return '$date: ôn $count thẻ';
  }

  @override
  String get statsOpen => 'Thống kê';

  @override
  String get ocrFromFile => 'Lấy chữ từ ảnh';

  @override
  String get ocrFromClipboard => 'Lấy chữ từ ảnh đã sao chép';

  @override
  String get ocrWorking => 'Đang nhận dạng chữ trên thiết bị…';

  @override
  String get ocrCheckText =>
      'Chữ được nhận dạng từ ảnh. Hãy kiểm tra và sửa trước khi đọc; nhận dạng có thể sai chữ hoặc dấu. Ảnh không được lưu.';

  @override
  String get ocrImageLabel => 'Ảnh dùng để nhận dạng chữ';

  @override
  String get ocrClear => 'Bỏ ảnh và chữ của nó';

  @override
  String get ocrNoText => 'Không tìm thấy chữ trong ảnh.';

  @override
  String get ocrNoClipboardImage =>
      'Bộ nhớ tạm không có ảnh. Hãy sao chép một ảnh hoặc chụp màn hình (Win+Shift+S) rồi thử lại.';

  @override
  String ocrNoLanguage(String language) {
    return 'Windows chưa có nhận dạng chữ cho $language. Hãy thêm ngôn ngữ đó trong Settings, Time & language, Language & region, kèm tính năng nhận dạng ký tự quang học (OCR); đã dùng các ngôn ngữ của người dùng thay thế.';
  }

  @override
  String get ocrBadImage => 'Tệp này không phải ảnh đọc được.';

  @override
  String get ocrFailed => 'Không nhận dạng được chữ.';

  @override
  String get ocrNoEngine =>
      'Windows chưa cài ngôn ngữ nhận dạng chữ nào. Hãy thêm một ngôn ngữ kèm tính năng nhận dạng ký tự quang học (OCR) trong Settings, Time & language, Language & region.';
}
