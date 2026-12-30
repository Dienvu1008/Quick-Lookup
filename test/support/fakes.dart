import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:quicklookup/core/datasets/pack_delivery.dart';
import 'package:quicklookup/core/platform/desktop.dart';
import 'package:quicklookup/core/platform/intake.dart';
import 'package:quicklookup/core/platform/ocr.dart';
import 'package:quicklookup/core/settings/app_settings.dart';
import 'package:quicklookup/core/speech/device_voice.dart';
import 'package:quicklookup/core/storage/image_files.dart';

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

/// A desktop runner driven by the test.
final class FakeDesktop implements DesktopIntegration {
  final lookupsController = StreamController<PopupRequest>.broadcast();
  final hiddenController = StreamController<void>.broadcast();
  final settingsController = StreamController<void>.broadcast();
  final List<AppSettings> configured = [];
  final List<String> calls = [];
  HotkeyStatus nextStatus = HotkeyStatus.ok;
  StartupState startupState = (packaged: false, enabled: false);

  @override
  bool get isSupported => true;
  @override
  Stream<PopupRequest> get lookups => lookupsController.stream;
  @override
  Stream<void> get hidden => hiddenController.stream;
  @override
  Stream<void> get settingsRequests => settingsController.stream;

  @override
  Future<HotkeyStatus> configure(AppSettings s, TrayTexts tray) async {
    configured.add(s);
    final r = nextStatus;
    nextStatus = HotkeyStatus.ok;
    return r;
  }

  @override
  Future<void> dismiss() async {
    calls.add('dismiss');
    hiddenController.add(null);
  }

  @override
  Future<void> openApp() async => calls.add('openApp');
  @override
  Future<void> painted(int seq, {String detail = ''}) async =>
      calls.add('painted $seq');
  @override
  Future<StartupState> startup() async => startupState;
  @override
  Future<bool> setStartup(bool enabled) async {
    startupState = (packaged: false, enabled: enabled);
    calls.add('startup $enabled');
    return true;
  }

  @override
  Future<void> quit() async => calls.add('quit');

  @override
  Future<void> log(String line) async {}
}

/// Android intake driven by the test.
final class FakeIntake implements Intake {
  FakeIntake({this.first});

  final IntakeRequest? first;
  final controller = StreamController<IntakeRequest>.broadcast();
  int toCallerCalls = 0;

  @override
  Future<IntakeRequest?> initial() async => first;
  @override
  Stream<IntakeRequest> get requests => controller.stream;
  @override
  Future<void> toCaller() async => toCallerCalls++;
}

/// A text recognizer that answers from a script, for widget tests.
final class FakeTextRecognizer implements TextRecognizer {
  FakeTextRecognizer({
    this.installed = const ['en-US'],
    this.outcome = const OcrText('', 'en-US'),
    this.clipboard,
  });

  final List<String> installed;
  OcrOutcome outcome;
  Uint8List? clipboard;
  final requests = <String?>[];

  @override
  bool get isSupported => true;

  @override
  Future<List<String>> languages() async => installed;

  @override
  Future<Uint8List?> clipboardImage() async => clipboard;

  @override
  Future<OcrOutcome> recognize(Uint8List image, {String? language}) async {
    requests.add(language);
    return outcome;
  }
}

/// An image picker that returns fixed bytes.
final class FakeImageFiles implements ImageFiles {
  FakeImageFiles(this.bytes);
  final Uint8List? bytes;

  @override
  Future<Uint8List?> pickImage() async => bytes;
}
