import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_info.dart';
import 'logging/app_logger.dart';
import 'sdk/lookup_gateway.dart';
import 'sdk/outcome.dart';
import 'speech/clip_player.dart';
import 'speech/device_voice.dart';
import 'storage/app_paths.dart';

/// Overridden in tests with sample-pack paths.
final appPathsProvider = FutureProvider<AppPaths>((ref) => AppPaths.resolve());

final loggerProvider = FutureProvider<AppLogger>((ref) async {
  final paths = await ref.watch(appPathsProvider.future);
  final sep = Platform.pathSeparator;
  return AppLogger(
    file: File('${paths.dataDirectory.path}${sep}logs${sep}app.log'),
  );
});

/// Speech parts; overridden in widget tests, where the platform plugins
/// (flutter_tts, audioplayers) are not available.
final speechSetupProvider = FutureProvider<SpeechSetup?>((ref) async {
  final paths = await ref.watch(appPathsProvider.future);
  final sep = Platform.pathSeparator;
  final clips = ClipPlayer(
    cacheDirectory: Directory('${paths.dataDirectory.path}${sep}audio_cache'),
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
