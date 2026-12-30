import 'dart:convert';
import 'dart:io';

/// How the Windows hotkey reads the selected text.
enum CaptureMethod {
  /// UI Automation first, then a simulated copy (clipboard saved and put
  /// back).
  auto,

  /// UI Automation only; the clipboard is never touched.
  uia,

  /// Simulated copy only.
  copy,

  /// The current clipboard text only.
  clipboard,
}

/// A global hotkey: Win32 `MOD_*` flags and a virtual-key code.
final class Hotkey {
  const Hotkey(this.modifiers, this.key);

  static const alt = 0x1;
  static const control = 0x2;
  static const shift = 0x4;
  static const win = 0x8;

  /// Ctrl+Alt+D (spike S1).
  static const standard = Hotkey(control | alt, 0x44);

  final int modifiers;
  final int key;

  /// Keys offered in settings: letters, digits, F1 to F12 and Space.
  static final keys = <int>[
    for (var k = 0x41; k <= 0x5A; k++) k,
    for (var k = 0x30; k <= 0x39; k++) k,
    for (var k = 0x70; k <= 0x7B; k++) k,
    0x20,
  ];

  static String keyName(int key) => switch (key) {
    >= 0x41 && <= 0x5A || >= 0x30 && <= 0x39 => String.fromCharCode(key),
    >= 0x70 && <= 0x7B => 'F${key - 0x6F}',
    0x20 => 'Space',
    _ => '0x${key.toRadixString(16)}',
  };

  /// "Ctrl+Alt+D".
  String get label => [
    if (modifiers & control != 0) 'Ctrl',
    if (modifiers & alt != 0) 'Alt',
    if (modifiers & shift != 0) 'Shift',
    if (modifiers & win != 0) 'Win',
    keyName(key),
  ].join('+');

  /// A modifier other than Shift alone is required, so typing never
  /// triggers it.
  bool get isValid =>
      keys.contains(key) && (modifiers & (control | alt | win)) != 0;

  @override
  bool operator ==(Object other) =>
      other is Hotkey && other.modifiers == modifiers && other.key == key;

  @override
  int get hashCode => Object.hash(modifiers, key);
}

/// Device settings. Stored as JSON in the data directory, not in the User
/// Database, so they never enter backups (domain model).
final class AppSettings {
  const AppSettings({
    this.hotkey = Hotkey.standard,
    this.capture = CaptureMethod.auto,
    this.keepInTray = true,
    this.dailyGoal = defaultDailyGoal,
  });

  static const defaultDailyGoal = 20;
  static const maxDailyGoal = 500;

  final Hotkey hotkey;
  final CaptureMethod capture;

  /// Closing the window keeps the app running in the tray, so the hotkey
  /// keeps working.
  final bool keepInTray;

  /// Ratings per day the user aims for (review statistics).
  final int dailyGoal;

  AppSettings copyWith({
    Hotkey? hotkey,
    CaptureMethod? capture,
    bool? keepInTray,
    int? dailyGoal,
  }) => AppSettings(
    hotkey: hotkey ?? this.hotkey,
    capture: capture ?? this.capture,
    keepInTray: keepInTray ?? this.keepInTray,
    dailyGoal: dailyGoal ?? this.dailyGoal,
  );

  Map<String, Object?> toJson() => {
    'hotkeyModifiers': hotkey.modifiers,
    'hotkeyKey': hotkey.key,
    'capture': capture.name,
    'keepInTray': keepInTray,
    'dailyGoal': dailyGoal,
  };

  /// Unknown or damaged values fall back to the defaults one by one.
  factory AppSettings.fromJson(Map<String, Object?> json) {
    const d = AppSettings();
    final mods = json['hotkeyModifiers'];
    final key = json['hotkeyKey'];
    final hotkey = mods is int && key is int ? Hotkey(mods, key) : d.hotkey;
    return AppSettings(
      hotkey: hotkey.isValid ? hotkey : d.hotkey,
      capture:
          CaptureMethod.values
              .where((c) => c.name == json['capture'])
              .firstOrNull ??
          d.capture,
      keepInTray: json['keepInTray'] is bool
          ? json['keepInTray']! as bool
          : d.keepInTray,
      dailyGoal: switch (json['dailyGoal']) {
        final int g when g >= 1 && g <= maxDailyGoal => g,
        _ => d.dailyGoal,
      },
    );
  }
}

/// Reads and writes `settings.json`.
final class SettingsStore {
  SettingsStore(this.file);

  final File file;

  Future<AppSettings> load() async {
    try {
      if (!file.existsSync()) return const AppSettings();
      final json = jsonDecode(await file.readAsString());
      return json is Map<String, Object?>
          ? AppSettings.fromJson(json)
          : const AppSettings();
    } on FormatException {
      return const AppSettings();
    } on FileSystemException {
      return const AppSettings();
    }
  }

  /// Pending writes per file, shared by every store of the same path (the
  /// settings provider can be rebuilt while a write is running).
  static final _pending = <String, Future<void>>{};

  /// Writes through a temporary file, so a crash never leaves half a file.
  /// Saves run one after the other; the last one wins.
  Future<void> save(AppSettings s) {
    final json = jsonEncode(s.toJson());
    final previous = _pending[file.path] ?? Future<void>.value();
    final next = previous.catchError((Object _) {}).then((_) async {
      file.parent.createSync(recursive: true);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(json, flush: true);
      // On Windows a reader (antivirus, indexer) can hold the old file for
      // a moment; replacing it then fails with "access denied".
      for (var attempt = 1; ; attempt++) {
        try {
          await tmp.rename(file.path);
          return;
        } on FileSystemException {
          if (attempt == 5) rethrow;
          await Future<void>.delayed(Duration(milliseconds: 50 * attempt));
        }
      }
    });
    _pending[file.path] = next;
    return next;
  }
}
