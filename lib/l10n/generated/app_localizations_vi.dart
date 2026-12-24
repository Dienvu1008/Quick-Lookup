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
  String get repair => 'Sửa';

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
}
