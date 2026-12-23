import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'outcome.dart';

/// What the app knows about the opened dictionary.
final class DictionaryStatus {
  DictionaryStatus({
    required this.packs,
    required this.problems,
    required this.languages,
    required this.openMilliseconds,
  });

  final List<PackInfo> packs;
  final List<BundledPackProblem> problems;
  final List<String> languages;
  final int openMilliseconds;
}

/// Where a pronunciation came from.
enum PronunciationSource { recording, deviceVoice, other }

/// Optional speech parts wired into the SDK when the gateway opens.
final class SpeechSetup {
  const SpeechSetup({required this.voice, this.playClip});

  /// The device voice (TTS fallback).
  final NativeOsTtsProvider voice;

  /// Plays audio-pack recordings; without it only the device voice is used.
  final Future<void> Function(AudioClip clip)? playClip;
}

/// The only owner of the [LexiconSdk] instance (ADR 0003). Features talk to
/// services built on this class, never to the SDK directly.
final class LookupGateway {
  LookupGateway._(this._sdk, this.status, this._logger);

  final LexiconSdk _sdk;
  final DictionaryStatus status;
  final LkpLogger _logger;

  /// Opens the packs shipped in [packDirectory] (with their `catalog.json`)
  /// read-only and in place. [dataDirectory] must be writable; it holds the
  /// User Database and the verification state.
  static Future<Outcome<LookupGateway>> open({
    required Directory packDirectory,
    required Directory dataDirectory,
    required String appVersion,
    SpeechSetup? speech,
    LkpLogger logger = const NoopLogger(),
  }) async {
    if (!File(
      '${packDirectory.path}${Platform.pathSeparator}catalog.json',
    ).existsSync()) {
      logger.log(LogEvent(LogLevel.warning, 'dictionary_no_catalog'));
      return const Unavailable('no-catalog');
    }
    if (!dataDirectory.existsSync()) {
      dataDirectory.createSync(recursive: true);
    }
    final builder = LexiconSdkBuilder()..withLogger(logger);
    if (speech != null) {
      builder.withTtsProviders(native: speech.voice);
      if (speech.playClip != null) builder.withAudioPlayer(speech.playClip!);
    }
    final sep = Platform.pathSeparator;
    final watch = Stopwatch()..start();
    final opened = await builder.openBundledPacks(
      directory: packDirectory,
      appVersion: appVersion,
      verificationState: File('${dataDirectory.path}${sep}pack_check.json'),
      userDatabase: File('${dataDirectory.path}${sep}user.sqlite'),
    );
    switch (opened) {
      case Success(:final value):
        final status = DictionaryStatus(
          packs: value.packs,
          problems: value.packProblems,
          languages: [for (final l in value.installedLanguages) l.tag]..sort(),
          openMilliseconds: watch.elapsedMilliseconds,
        );
        logger.log(
          LogEvent(
            LogLevel.info,
            'dictionary_opened',
            context: {
              'ms': status.openMilliseconds,
              'packs': status.packs.length,
              'problems': status.problems.length,
            },
          ),
        );
        if (value.packs.isEmpty) {
          await value.close();
          return const Unavailable('no-usable-pack');
        }
        return Ready(LookupGateway._(value, status, logger));
      case Failure(:final error):
        logger.log(LogEvent.fromError(error));
        return Failed(error.message);
    }
  }

  /// Says [text] in [languageTag]: the word's recording when an audio pack
  /// has one, else the device voice. A missing voice is `Unavailable`.
  Future<Outcome<PronunciationSource>> pronounce(
    String text,
    String languageTag,
  ) async {
    final lang = LanguageCode.parse(languageTag);
    if (lang case Failure()) return const Unavailable('bad-language');
    final r = await _sdk.speak(text, lang.valueOrNull!);
    switch (r) {
      case Success(:final value):
        return Ready(switch (value.source) {
          TtsSource.localAsset => PronunciationSource.recording,
          TtsSource.nativeOs => PronunciationSource.deviceVoice,
          TtsSource.optionalProvider => PronunciationSource.other,
        });
      case Failure(:final error):
        _logger.log(LogEvent.fromError(error, level: LogLevel.warning));
        return switch (error) {
          // The chain reports "no voice installed" as NotFoundError and a
          // failing provider as ProviderUnavailableError.
          ProviderUnavailableError() ||
          NotFoundError() => const Unavailable('no-voice'),
          CapabilityUnavailableError() => const Unavailable('no-speech'),
          _ => Failed(error.message),
        };
    }
  }

  Future<void> close() async {
    await _sdk.close();
  }
}
