import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

/// Local diagnostic log (privacy document, section 1). It records SDK and app
/// events as `LogEvent`s, whose context the SDK sanitizes: free text is
/// replaced by a redacted summary, so lookup text, notes and clipboard
/// content never reach the file. Nothing is sent anywhere.
final class AppLogger implements LkpLogger {
  AppLogger({
    required this.file,
    this.maxBytes = 512 * 1024,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final File file;

  /// When the file grows past this size it is moved to `<name>.1` and a new
  /// file starts, so at most two files of this size exist.
  final int maxBytes;
  final DateTime Function() _clock;

  File get previous => File('${file.path}.1');

  @override
  void log(LogEvent event) {
    final line =
        '${_clock().toUtc().toIso8601String()} '
        '${event.level.name} ${event.code}'
        '${event.context.isEmpty ? '' : ' ${event.context}'}\n';
    if (kDebugMode) debugPrint('QL ${line.trimRight()}');
    try {
      file.parent.createSync(recursive: true);
      if (file.existsSync() && file.lengthSync() + line.length > maxBytes) {
        if (previous.existsSync()) previous.deleteSync();
        file.renameSync(previous.path);
      }
      file.writeAsStringSync(line, mode: FileMode.append, flush: true);
    } on FileSystemException {
      // Logging must never break the app.
    }
  }

  void info(String code, [Map<String, Object?> context = const {}]) =>
      log(LogEvent(LogLevel.info, code, context: context));

  void warning(String code, [Map<String, Object?> context = const {}]) =>
      log(LogEvent(LogLevel.warning, code, context: context));
}
