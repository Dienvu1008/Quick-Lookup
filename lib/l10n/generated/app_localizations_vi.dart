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
}
