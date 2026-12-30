import 'package:flutter_tts/flutter_tts.dart';
import '../languages/language_registry.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

/// One installed device voice.
typedef EngineVoice = ({String name, String locale});

/// The few operations of a device speech engine the app needs. Exists so the
/// provider can be tested without the platform plugin.
abstract interface class VoiceEngine {
  /// Null when the platform cannot tell (some Windows engines).
  Future<bool?> isLanguageAvailable(String locale);

  /// Installed voices, or null when the platform cannot list them.
  Future<List<EngineVoice>?> voices();

  /// True when the engine accepted the language.
  Future<bool> setLanguage(String locale);
  Future<void> speak(String text);
  Future<void> stop();
}

/// [VoiceEngine] over `flutter_tts` (Android TextToSpeech, Windows SAPI/OneCore).
final class FlutterTtsEngine implements VoiceEngine {
  FlutterTtsEngine([FlutterTts? tts]) : _tts = tts ?? FlutterTts();
  final FlutterTts _tts;

  @override
  Future<bool?> isLanguageAvailable(String locale) async {
    try {
      final r = await _tts.isLanguageAvailable(locale);
      return r is bool ? r : null;
    } on Object {
      return null;
    }
  }

  @override
  Future<List<EngineVoice>?> voices() async {
    try {
      final raw = await _tts.getVoices;
      if (raw is! List) return null;
      return [
        for (final v in raw)
          if (v is Map && v['name'] != null && v['locale'] != null)
            (
              name: v['name'].toString(),
              locale: v['locale'].toString().replaceAll('_', '-'),
            ),
      ];
    } on Object {
      return null;
    }
  }

  @override
  Future<bool> setLanguage(String locale) async {
    final r = await _tts.setLanguage(locale);
    // Android returns 1 on success and 0 on failure; Windows returns null.
    return r != 0 && r != false;
  }

  @override
  Future<void> speak(String text) async {
    await _tts.awaitSpeakCompletion(true);
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
  }
}

/// The device voice as the SDK's native TTS provider.
///
/// The SDK's provider chain uses the native provider only when [listVoices]
/// is non-empty, and reports "no voice" otherwise. A missing voice must be
/// visible to the UI (spike S7: Chinese was missing on the test phone).
final class DeviceVoice implements NativeOsTtsProvider {
  DeviceVoice(this._engine);

  final VoiceEngine _engine;

  /// Locale asked from the engine for each dictionary language.
  static final locales = {for (final l in Languages.all) l.tag: l.ttsLocale};

  static String localeFor(LanguageCode language) =>
      locales[language.language] ?? language.tag;

  @override
  String get name => 'device-voice';

  @override
  bool get isCloud => false;

  @override
  bool get isEnabled => true;

  @override
  Future<bool> canSpeak(String text, LanguageCode language) async =>
      (await listVoices(language)).isNotEmpty;

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async {
    final locale = localeFor(language);
    final available = await _engine.isLanguageAvailable(locale);
    if (available == false) return const [];
    final all = await _engine.voices();
    final matching = [
      for (final v in all ?? const <EngineVoice>[])
        if (v.locale.toLowerCase().split('-').first == language.language)
          Voice(
            id: v.name,
            name: v.name,
            language: language,
            providerName: name,
          ),
    ];
    if (matching.isNotEmpty) return matching;
    // The engine says the language works but lists no voice for it, or cannot
    // list voices at all: offer its default voice and let speak() decide.
    if (available == true || all == null) {
      return [
        Voice(
          id: 'default',
          name: 'default',
          language: language,
          providerName: name,
        ),
      ];
    }
    return const [];
  }

  @override
  Future<Result<void, LkpError>> speak(
    String text,
    LanguageCode language, {
    String? voiceId,
    double? rate,
  }) async {
    final locale = localeFor(language);
    try {
      if (await _engine.isLanguageAvailable(locale) == false ||
          !await _engine.setLanguage(locale)) {
        return Failure(ProviderUnavailableError('no-voice:${language.tag}'));
      }
      await _engine.speak(text);
      return const Success(null);
    } on Object {
      return const Failure(ProviderUnavailableError('voice-engine-error'));
    }
  }
}
