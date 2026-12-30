import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_info.dart';
import 'datasets/pack_delivery.dart';
import 'logging/app_logger.dart';
import 'platform/desktop.dart';
import 'platform/intake.dart';
import 'sdk/lookup_gateway.dart';
import 'sdk/outcome.dart';
import 'platform/ocr.dart';
import 'settings/app_settings.dart';
import 'storage/image_files.dart';
import 'speech/clip_player.dart';
import 'speech/device_voice.dart';
import 'storage/app_paths.dart';
import 'storage/backup_files.dart';

/// Development override: `--dart-define=QL_PACK_DIR=...`.
const _packDirOverride = String.fromEnvironment('QL_PACK_DIR');

/// How packs reach the device: Play Asset Delivery on Android, the install
/// folder on Windows (ADR 0004).
final packDeliveryProvider = FutureProvider<PackDelivery>((ref) async {
  if (_packDirOverride.isNotEmpty) {
    return BundledPackDelivery(Directory(_packDirOverride));
  }
  if (Platform.isAndroid) {
    return PlayAssetPackDelivery(
      catalogJson: await rootBundle.loadString('assets/catalog/catalog.json'),
    );
  }
  final sep = Platform.pathSeparator;
  return BundledPackDelivery(
    Directory('${File(Platform.resolvedExecutable).parent.path}${sep}packs'),
  );
});

/// Overridden in tests with sample-pack paths. Invalidate it after a
/// language is installed or removed: it rebuilds the pack view and the
/// gateway reopens.
final appPathsProvider = FutureProvider<AppPaths>(
  (ref) async => AppPaths.resolve(await ref.watch(packDeliveryProvider.future)),
);

final loggerProvider = FutureProvider<AppLogger>((ref) async {
  final data = (await ref.watch(appPathsProvider.future)).dataDirectory;
  final sep = Platform.pathSeparator;
  return AppLogger(file: File('${data.path}${sep}logs${sep}app.log'));
});

/// Speech parts; overridden in widget tests, where the platform plugins
/// (flutter_tts, audioplayers) are not available.
final speechSetupProvider = FutureProvider<SpeechSetup?>((ref) async {
  final data = (await ref.watch(appPathsProvider.future)).dataDirectory;
  final sep = Platform.pathSeparator;
  final clips = ClipPlayer(
    cacheDirectory: Directory('${data.path}${sep}audio_cache'),
  );
  ref.onDispose(clips.dispose);
  return SpeechSetup(
    voice: DeviceVoice(FlutterTtsEngine()),
    playClip: clips.play,
  );
});

/// The opened dictionary. Disposing the provider closes the SDK.
final gatewayProvider = FutureProvider<Outcome<LookupGateway>>((ref) async {
  final paths = await ref.watch(appPathsProvider.future);
  final logger = await ref.watch(loggerProvider.future);
  final speech = await ref.watch(speechSetupProvider.future);
  final outcome = await LookupGateway.open(
    packDirectory: paths.packDirectory,
    dataDirectory: paths.dataDirectory,
    appVersion: AppInfo.appVersion,
    speech: speech,
    logger: logger,
  );
  if (outcome case Ready(:final value)) {
    ref.onDispose(value.close);
  }
  return outcome;
});

/// States of every dictionary asset pack, refreshed on each change event.
final languageStatesProvider = StreamProvider<Map<String, DeliveryState>>((
  ref,
) async* {
  final delivery = await ref.watch(packDeliveryProvider.future);
  final packs = PlayAssetPackDelivery.allAssetPacks;
  yield await delivery.states(packs);
  await for (final _ in delivery.changes) {
    yield await delivery.states(packs);
  }
});

/// Save and open dialogs for backup files; overridden in tests.
final backupFilesProvider = Provider<BackupFiles>(
  (ref) => const PickerBackupFiles(),
);

/// The Windows hotkey, popup and tray; a no-op elsewhere and in tests.
final desktopProvider = Provider<DesktopIntegration>(
  (ref) => WindowsDesktop.forPlatform(),
);

/// Device settings from `settings.json` in the data directory.
final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  SettingsStore? _store;

  @override
  Future<AppSettings> build() async {
    final data = (await ref.watch(appPathsProvider.future)).dataDirectory;
    final sep = Platform.pathSeparator;
    _store = SettingsStore(File('${data.path}${sep}settings.json'));
    return _store!.load();
  }

  Future<void> save(AppSettings next) async {
    state = AsyncData(next);
    await _store?.save(next);
  }
}

/// Text from other apps (Android); a no-op elsewhere and in tests.
final intakeProvider = Provider<Intake>((ref) => AndroidIntake.forPlatform());

/// On-device text recognition (Windows OCR; none elsewhere, ADR 0009).
final textRecognizerProvider = Provider<TextRecognizer>(
  (ref) => platformTextRecognizer(),
);

/// The image open dialog for text recognition.
final imageFilesProvider = Provider<ImageFiles>(
  (ref) => const PickerImageFiles(),
);
