import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:quicklookup/core/speech/device_voice.dart';

/// A device voice engine that records calls. [available] lists the locales
/// it has a voice for; null means "cannot tell".
final class FakeVoiceEngine implements VoiceEngine {
  FakeVoiceEngine({this.available, this.throwOnSpeak = false});

  final Set<String>? available;
  final bool throwOnSpeak;
  final List<String> spoken = [];
  final List<String> languagesSet = [];

  @override
  Future<bool?> isLanguageAvailable(String locale) async =>
      available?.contains(locale);

  @override
  Future<List<EngineVoice>?> voices() async => available == null
      ? null
      : [for (final l in available!) (name: 'voice-$l', locale: l)];

  @override
  Future<bool> setLanguage(String locale) async {
    languagesSet.add(locale);
    return available == null || available!.contains(locale);
  }

  @override
  Future<void> speak(String text) async {
    if (throwOnSpeak) throw StateError('engine failed');
    spoken.add(text);
  }

  @override
  Future<void> stop() async {}
}

/// Records the clips the SDK asks the app to play.
final class FakeClipPlayer {
  final List<AudioClip> played = [];
  Future<void> play(AudioClip clip) async => played.add(clip);
}
