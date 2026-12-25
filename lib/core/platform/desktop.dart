import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import '../settings/app_settings.dart';

/// A hotkey lookup from the Windows runner: the text it read and how.
final class PopupRequest {
  const PopupRequest({
    required this.seq,
    required this.text,
    required this.source,
    this.elevatedTarget = false,
    this.copySkipped = false,
    this.sentAtMicros = 0,
  });

  /// Wall-clock time the runner sent it (timing log only).
  final int sentAtMicros;

  final int seq;
  final String text;

  /// `uia`, `copy`, `clipboard` or `none`.
  final String source;

  /// The foreground window runs as administrator; its selection cannot be
  /// read (UIPI).
  final bool elevatedTarget;

  /// No simulated copy was made because the clipboard could not be saved
  /// completely.
  final bool copySkipped;
}

/// Texts of the tray menu, in the UI language.
typedef TrayTexts = ({
  String open,
  String clipboard,
  String settings,
  String quit,
  String tooltip,
});

/// Result of registering the hotkey.
enum HotkeyStatus { ok, inUse, invalid, unsupported }

/// Start at sign-in as the OS reports it.
typedef StartupState = ({bool packaged, bool enabled});

/// The system-wide lookup of the desktop runner (ADR 0003, `PopupWindow`
/// and `HotkeyService`). Other platforms use [NoDesktop].
abstract interface class DesktopIntegration {
  bool get isSupported;

  /// Hotkey lookups.
  Stream<PopupRequest> get lookups;

  /// The popup was hidden (Esc, click elsewhere, Alt+F4).
  Stream<void> get hidden;

  /// The tray menu asked for the settings screen.
  Stream<void> get settingsRequests;

  Future<HotkeyStatus> configure(AppSettings settings, TrayTexts tray);

  /// Hides the popup and gives the focus back.
  Future<void> dismiss();

  /// Shows the normal app window (from the popup: the full entry).
  Future<void> openApp();

  /// Tells the runner the popup content is painted (timing log).
  Future<void> painted(int seq, {String detail = ''});

  Future<StartupState> startup();
  Future<bool> setStartup(bool enabled);
  Future<void> quit();

  /// A line in the runner's timing log (only written when QL_DESKTOP_LOG is
  /// set). Never pass user text.
  Future<void> log(String line);
}

/// Platforms without a desktop runner.
final class NoDesktop implements DesktopIntegration {
  const NoDesktop();

  @override
  bool get isSupported => false;
  @override
  Stream<PopupRequest> get lookups => const Stream.empty();
  @override
  Stream<void> get hidden => const Stream.empty();
  @override
  Stream<void> get settingsRequests => const Stream.empty();
  @override
  Future<HotkeyStatus> configure(AppSettings s, TrayTexts t) async =>
      HotkeyStatus.unsupported;
  @override
  Future<void> dismiss() async {}
  @override
  Future<void> openApp() async {}
  @override
  Future<void> painted(int seq, {String detail = ''}) async {}
  @override
  Future<StartupState> startup() async => (packaged: false, enabled: false);
  @override
  Future<bool> setStartup(bool enabled) async => false;
  @override
  Future<void> quit() async {}
  @override
  Future<void> log(String line) async {}
}

/// The Windows runner, over the `ql/desktop` method channel
/// (`windows/runner/flutter_window.cpp`).
final class WindowsDesktop implements DesktopIntegration {
  WindowsDesktop([MethodChannel? channel])
    : _channel = channel ?? const MethodChannel('ql/desktop') {
    _channel.setMethodCallHandler(_onCall);
  }

  final MethodChannel _channel;
  final _lookups = StreamController<PopupRequest>.broadcast();
  final _hidden = StreamController<void>.broadcast();
  final _settings = StreamController<void>.broadcast();

  static DesktopIntegration forPlatform() =>
      Platform.isWindows ? WindowsDesktop() : const NoDesktop();

  Future<Object?> _onCall(MethodCall call) async {
    final a = call.arguments is Map
        ? Map<String, Object?>.from(call.arguments as Map)
        : const <String, Object?>{};
    switch (call.method) {
      case 'lookup':
        _lookups.add(
          PopupRequest(
            seq: a['seq'] as int? ?? 0,
            text: a['text'] as String? ?? '',
            source: a['source'] as String? ?? 'none',
            elevatedTarget: a['elevated'] as bool? ?? false,
            copySkipped: a['copySkipped'] as bool? ?? false,
            sentAtMicros: (a['sentAtMicros'] as num?)?.toInt() ?? 0,
          ),
        );
      case 'hidden':
        _hidden.add(null);
      case 'openSettings':
        _settings.add(null);
    }
    return null;
  }

  @override
  bool get isSupported => true;
  @override
  Stream<PopupRequest> get lookups => _lookups.stream;
  @override
  Stream<void> get hidden => _hidden.stream;
  @override
  Stream<void> get settingsRequests => _settings.stream;

  @override
  Future<HotkeyStatus> configure(AppSettings s, TrayTexts tray) async {
    final r = await _channel.invokeMapMethod<String, Object?>('configure', {
      'modifiers': s.hotkey.modifiers,
      'key': s.hotkey.key,
      'capture': s.capture.name,
      'keepInTray': s.keepInTray,
      'trayOpen': tray.open,
      'trayClipboard': tray.clipboard,
      'traySettings': tray.settings,
      'trayQuit': tray.quit,
      'trayTooltip': tray.tooltip,
    });
    return switch (r?['hotkey']) {
      'ok' => HotkeyStatus.ok,
      'in-use' => HotkeyStatus.inUse,
      _ => HotkeyStatus.invalid,
    };
  }

  @override
  Future<void> dismiss() => _channel.invokeMethod('dismiss');
  @override
  Future<void> openApp() => _channel.invokeMethod('openApp');
  @override
  Future<void> painted(int seq, {String detail = ''}) =>
      _channel.invokeMethod('painted', {
        'seq': seq,
        'detail': detail,
        'sentAtMicros': DateTime.now().microsecondsSinceEpoch,
      });

  @override
  Future<StartupState> startup() async {
    final r = await _channel.invokeMapMethod<String, Object?>('getStartup');
    return (
      packaged: r?['packaged'] as bool? ?? false,
      enabled: r?['enabled'] as bool? ?? false,
    );
  }

  @override
  Future<bool> setStartup(bool enabled) async =>
      await _channel.invokeMethod<bool>('setStartup', {'enabled': enabled}) ??
      false;

  @override
  Future<void> quit() => _channel.invokeMethod('quit');

  @override
  Future<void> log(String line) => _channel.invokeMethod('log', {'line': line});
}
