import 'dart:async';
import 'dart:io';

import '../../core/platform/desktop.dart';
import 'popup_controller.dart';

/// Resident soak for acceptance A-12 (no crash or hang after 8 hours,
/// memory growth within P-09). Runs only when the environment variable
/// `QL_SOAK_SECONDS` is set: every that many seconds the popup looks up the
/// next sample word in the parked (off-screen) window and closes it, without
/// history. Every 10 minutes the resident memory goes to the runner's log
/// (`QL_DESKTOP_LOG`). Nothing of this runs in normal use.
final class PopupSoak {
  PopupSoak._(this._popup, this._desktop, this._interval);

  static PopupSoak? startIfRequested(
    PopupController popup,
    DesktopIntegration desktop,
  ) {
    final s = int.tryParse(Platform.environment['QL_SOAK_SECONDS'] ?? '');
    if (s == null || s <= 0 || !desktop.isSupported) return null;
    return PopupSoak._(popup, desktop, Duration(seconds: s)).._start();
  }

  static const _words = [
    'house',
    'run',
    'give up',
    'Haus',
    'Zeit',
    'anrufen',
    'nhà',
    'học',
    '学习',
    '中国',
    'comprehensive',
    'bank',
    'looked',
    'children',
    'Kinder',
  ];

  final PopupController _popup;
  final DesktopIntegration _desktop;
  final Duration _interval;
  Timer? _timer;
  Timer? _report;
  int _count = 0;
  final _started = DateTime.now();

  void _start() {
    _log();
    _timer = Timer.periodic(_interval, (_) async {
      final word = _words[_count % _words.length];
      _count++;
      await _popup.show(
        PopupRequest(seq: -_count, text: word, source: 'soak'),
        record: false,
      );
      await Future<void>.delayed(const Duration(seconds: 2));
      _popup.clear();
    });
    _report = Timer.periodic(const Duration(minutes: 10), (_) => _log());
  }

  void _log() {
    final minutes = DateTime.now().difference(_started).inMinutes;
    final mb = ProcessInfo.currentRss ~/ (1024 * 1024);
    _desktop.log('soak $minutes min, $_count lookups, rss $mb MB').ignore();
  }

  void stop() {
    _timer?.cancel();
    _report?.cancel();
  }
}
