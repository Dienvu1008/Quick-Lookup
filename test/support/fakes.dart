import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:quicklookup/core/datasets/pack_delivery.dart';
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

/// A Play-like delivery driven by the test.
final class FakePackDelivery implements PackDelivery {
  FakePackDelivery({
    required this.directory,
    Map<String, DeliveryState>? states,
  }) : stateMap = {...?states};

  final Directory directory;
  final Map<String, DeliveryState> stateMap;
  final List<List<String>> installs = [];
  bool failInstall = false;
  final List<String> removals = [];
  final _changes = StreamController<String>.broadcast();

  void emit(String name, DeliveryState s) {
    stateMap[name] = s;
    _changes.add(name);
  }

  @override
  bool get canManageLanguages => true;

  @override
  Future<Directory> preparePackDirectory(Directory dataDirectory) async =>
      directory;

  @override
  Future<Map<String, DeliveryState>> states(List<String> assetPacks) async => {
    for (final a in assetPacks)
      a: stateMap[a] ?? const DeliveryState(DeliveryStatus.notInstalled),
  };

  @override
  Future<void> install(List<String> assetPacks) async {
    installs.add(assetPacks);
    if (failInstall) {
      throw PlatformException(code: 'fetch', message: 'No APKs available');
    }
  }

  @override
  Future<void> remove(String assetPack) async => removals.add(assetPack);

  @override
  Stream<String> get changes => _changes.stream;
}

/// Records the clips the SDK asks the app to play.
final class FakeClipPlayer {
  final List<AudioClip> played = [];
  Future<void> play(AudioClip clip) async => played.add(clip);
}
