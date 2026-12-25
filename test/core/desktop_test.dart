import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/platform/desktop.dart';
import 'package:quicklookup/core/settings/app_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('settings', () {
    test('hotkey labels and validity', () {
      expect(Hotkey.standard.label, 'Ctrl+Alt+D');
      expect(
        const Hotkey(Hotkey.shift | Hotkey.win, 0x70).label,
        'Shift+Win+F1',
      );
      expect(Hotkey.standard.isValid, isTrue);
      expect(
        const Hotkey(Hotkey.shift, 0x44).isValid,
        isFalse,
        reason: 'Shift alone would fire while typing',
      );
      expect(const Hotkey(Hotkey.control, 0x07).isValid, isFalse);
    });

    test('round trip, and damaged values fall back one by one', () {
      const s = AppSettings(
        hotkey: Hotkey(Hotkey.control | Hotkey.shift, 0x4C),
        capture: CaptureMethod.uia,
        keepInTray: false,
      );
      final back = AppSettings.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, Object?>,
      );
      expect(back.hotkey, s.hotkey);
      expect(back.capture, CaptureMethod.uia);
      expect(back.keepInTray, isFalse);

      final damaged = AppSettings.fromJson({
        'hotkeyModifiers': 4,
        'hotkeyKey': 0x44,
        'capture': 'telepathy',
        'keepInTray': 'yes',
      });
      expect(damaged.hotkey, Hotkey.standard);
      expect(damaged.capture, CaptureMethod.auto);
      expect(damaged.keepInTray, isTrue);
    });

    test('the store survives a missing or corrupt file', () async {
      final dir = Directory.systemTemp.createTempSync('ql_settings_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final store = SettingsStore(File('${dir.path}/settings.json'));
      expect((await store.load()).hotkey, Hotkey.standard);
      await store.save(const AppSettings(capture: CaptureMethod.copy));
      await store.save(const AppSettings(capture: CaptureMethod.clipboard));
      expect((await store.load()).capture, CaptureMethod.clipboard);
      File('${dir.path}/settings.json').writeAsStringSync('{not json');
      expect((await store.load()).capture, CaptureMethod.auto);
    });
  });

  group('Windows channel', () {
    const channel = MethodChannel('ql/desktop-test');
    final calls = <MethodCall>[];
    late WindowsDesktop desktop;

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'configure' => {'hotkey': 'in-use'},
              'getStartup' => {'packaged': true, 'enabled': false},
              'setStartup' => false,
              _ => null,
            };
          });
      desktop = WindowsDesktop(channel);
    });

    test('configure sends the settings and the tray texts', () async {
      final status = await desktop.configure(
        const AppSettings(capture: CaptureMethod.uia, keepInTray: false),
        (open: 'O', clipboard: 'C', settings: 'S', quit: 'Q', tooltip: 'T'),
      );
      expect(status, HotkeyStatus.inUse);
      final a = calls.single.arguments as Map;
      expect(a['modifiers'], Hotkey.control | Hotkey.alt);
      expect(a['key'], 0x44);
      expect(a['capture'], 'uia');
      expect(a['keepInTray'], false);
      expect(a['trayQuit'], 'Q');
      expect(await desktop.startup(), (packaged: true, enabled: false));
      expect(await desktop.setStartup(true), isFalse);
    });

    test('runner calls become events', () async {
      final lookups = <PopupRequest>[];
      final sub = desktop.lookups.listen(lookups.add);
      var hidden = 0;
      final sub2 = desktop.hidden.listen((_) => hidden++);
      Future<void> send(String method, [Object? args]) =>
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .handlePlatformMessage(
                channel.name,
                const StandardMethodCodec().encodeMethodCall(
                  MethodCall(method, args),
                ),
                (_) {},
              );
      await send('lookup', {
        'seq': 3,
        'text': 'house',
        'source': 'uia',
        'elevated': false,
        'copySkipped': true,
      });
      await send('hidden');
      await Future<void>.delayed(Duration.zero);
      expect(lookups.single.text, 'house');
      expect(lookups.single.seq, 3);
      expect(lookups.single.source, 'uia');
      expect(lookups.single.copySkipped, isTrue);
      expect(hidden, 1);
      await sub.cancel();
      await sub2.cancel();
    });
  });
}
