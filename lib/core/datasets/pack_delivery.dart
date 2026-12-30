import 'dart:async';
import '../languages/language_registry.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'pack_view.dart';

/// Where the packs of one dictionary language come from (ADR 0004).
/// Android: `lang_<code>` holds core, ext and media; `audio_<code>` the
/// recordings. Windows ships every pack inside the MSIX.
final class LanguagePacks {
  const LanguagePacks(this.language);
  final String language;
  String get mainAssetPack => 'lang_$language';
  String get audioAssetPack => 'audio_$language';
  List<String> get assetPacks => [mainAssetPack, audioAssetPack];
}

/// The dictionary languages of dataset 2026.12.18.
final dictionaryLanguages = [
  for (final l in Languages.inDataset) LanguagePacks(l.tag),
];

/// Asset pack of a pack id (`de-core` -> `lang_de`, `de-audio` -> `audio_de`).
String assetPackOf(String packId) {
  final i = packId.indexOf('-');
  if (i < 0) return packId;
  final lang = packId.substring(0, i);
  return packId.endsWith('-audio') ? 'audio_$lang' : 'lang_$lang';
}

enum DeliveryStatus {
  notInstalled,
  pending,
  downloading,
  transferring,
  installed,
  waitingForWifi,
  needsConfirmation,
  failed,
  canceled,

  /// The asset pack is not part of this build (development bundles).
  notInBuild,
  unknown,
}

/// State of one asset pack.
final class DeliveryState {
  const DeliveryState(
    this.status, {
    this.downloaded = 0,
    this.total = 0,
    this.error = 0,
  });
  final DeliveryStatus status;
  final int downloaded;
  final int total;
  final int error;

  double? get progress => total > 0 ? downloaded / total : null;
  bool get isBusy =>
      status == DeliveryStatus.pending ||
      status == DeliveryStatus.downloading ||
      status == DeliveryStatus.transferring;

  /// Play Asset Delivery `AssetPackStatus` codes.
  static DeliveryStatus statusOf(int code) => switch (code) {
    1 => DeliveryStatus.pending,
    2 => DeliveryStatus.downloading,
    3 => DeliveryStatus.transferring,
    4 => DeliveryStatus.installed,
    5 => DeliveryStatus.failed,
    6 => DeliveryStatus.canceled,
    7 => DeliveryStatus.waitingForWifi,
    8 => DeliveryStatus.notInstalled,
    9 => DeliveryStatus.needsConfirmation,
    -1 => DeliveryStatus.notInBuild,
    _ => DeliveryStatus.unknown,
  };
}

/// Platform part of dataset delivery.
abstract interface class PackDelivery {
  /// False on Windows, where the MSIX holds every pack.
  bool get canManageLanguages;

  /// The directory the SDK opens, prepared for the packs installed now.
  Future<Directory> preparePackDirectory(Directory dataDirectory);

  /// States of the given asset packs.
  Future<Map<String, DeliveryState>> states(List<String> assetPacks);

  Future<void> install(List<String> assetPacks);
  Future<void> remove(String assetPack);

  /// Fires when an asset pack changes state.
  Stream<String> get changes;
}

/// Windows: `packs/` beside the executable (the MSIX install folder, spike
/// S5), or a development override.
final class BundledPackDelivery implements PackDelivery {
  BundledPackDelivery(this.directory);
  final Directory directory;

  @override
  bool get canManageLanguages => false;

  @override
  Future<Directory> preparePackDirectory(Directory dataDirectory) async =>
      directory;

  @override
  Future<Map<String, DeliveryState>> states(List<String> assetPacks) async => {
    for (final a in assetPacks)
      a: const DeliveryState(DeliveryStatus.installed),
  };

  @override
  Future<void> install(List<String> assetPacks) async {}

  @override
  Future<void> remove(String assetPack) async {}

  @override
  Stream<String> get changes => const Stream.empty();
}

/// Android: Play Asset Delivery through the `ql/packs` channel, joined into
/// one directory with [buildPackView]. A development fallback directory
/// (packs pushed with adb to the app's external files directory) is used as
/// one more source.
final class PlayAssetPackDelivery implements PackDelivery {
  PlayAssetPackDelivery({
    required this.catalogJson,
    MethodChannel? channel,
    EventChannel? events,
  }) : _channel = channel ?? const MethodChannel('ql/packs'),
       _events = events ?? const EventChannel('ql/packs/events');

  /// The `catalog.json` of the shipped dataset release (an app asset).
  final String catalogJson;
  final MethodChannel _channel;
  final EventChannel _events;

  static List<String> get allAssetPacks => [
    for (final l in dictionaryLanguages) ...l.assetPacks,
  ];

  @override
  bool get canManageLanguages => true;

  Future<Map<String, String>> _locations() async {
    try {
      final raw = await _channel.invokeMapMethod<String, String?>(
        'locations',
        allAssetPacks,
      );
      return {
        for (final e in (raw ?? const {}).entries)
          if (e.value != null) e.key: e.value!,
      };
    } on PlatformException {
      return const {};
    }
  }

  /// Asset packs meant to be on the device right after install. Play starts
  /// them by itself; the app requests them too if they are still missing
  /// (for example after the user cleared storage, or in local testing).
  static const fastFollow = ['lang_en', 'lang_vi'];

  @override
  Future<Directory> preparePackDirectory(Directory dataDirectory) async {
    final locations = await _locations();
    final missing = [
      for (final p in fastFollow)
        if (!locations.containsKey(p)) p,
    ];
    if (missing.isNotEmpty) {
      final s = await states(missing);
      final toFetch = [
        for (final p in missing)
          if (s[p]?.status == DeliveryStatus.notInstalled ||
              s[p]?.status == DeliveryStatus.canceled ||
              s[p]?.status == DeliveryStatus.failed)
            p,
      ];
      if (toFetch.isNotEmpty) {
        unawaited(install(toFetch).catchError((Object _) {}));
      }
    }
    final sources = [for (final p in locations.values) Directory(p)];
    final dev = await _channel.invokeMethod<String>('devPackDirectory');
    if (dev != null && Directory(dev).existsSync()) sources.add(Directory(dev));
    final view = await buildPackView(
      catalog: jsonDecode(catalogJson) as Map<String, Object?>,
      sources: sources,
      target: Directory(
        '${dataDirectory.path}${Platform.pathSeparator}pack_view',
      ),
    );
    return view.directory;
  }

  @override
  Future<Map<String, DeliveryState>> states(List<String> assetPacks) async {
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>(
        'states',
        assetPacks,
      );
      return {
        for (final e in (raw ?? const {}).entries)
          if (e.value case final Map<Object?, Object?> m)
            e.key: DeliveryState(
              DeliveryState.statusOf((m['status'] as int?) ?? 0),
              downloaded: (m['downloaded'] as int?) ?? 0,
              total: (m['total'] as int?) ?? 0,
              error: (m['error'] as int?) ?? 0,
            ),
      };
    } on PlatformException {
      // Not installed from Play (development build): nothing to report.
      return {
        for (final a in assetPacks)
          a: const DeliveryState(DeliveryStatus.unknown),
      };
    }
  }

  @override
  Future<void> install(List<String> assetPacks) =>
      _channel.invokeMethod<void>('fetch', assetPacks);

  @override
  Future<void> remove(String assetPack) async {
    await _channel.invokeMethod<void>('remove', assetPack);
    // Play reports no state change when a pack is removed (found on device,
    // 2026-12-24), so the app announces it itself.
    _local.add(assetPack);
  }

  final _local = StreamController<String>.broadcast();

  @override
  Stream<String> get changes {
    late StreamController<String> out;
    StreamSubscription<String>? platform;
    StreamSubscription<String>? local;
    out = StreamController<String>(
      onListen: () {
        platform = _events
            .receiveBroadcastStream()
            .map((e) => (e as Map)['name'] as String)
            .listen(out.add, onError: out.addError);
        local = _local.stream.listen(out.add);
      },
      onCancel: () async {
        await platform?.cancel();
        await local?.cancel();
      },
    );
    return out.stream;
  }
}
