import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

/// Plays pronunciation recordings of audio packs. The SDK hands over MP3
/// bytes; they are written once to a cache file and played from there, which
/// works on Android and Windows (spike S7).
final class ClipPlayer {
  ClipPlayer({required Directory cacheDirectory, AudioPlayer? player})
    : _cache = cacheDirectory,
      _player = player ?? AudioPlayer();

  final Directory _cache;
  final AudioPlayer _player;

  /// Cache file for [clip]; same id gives the same file.
  File fileFor(AudioClip clip) {
    final safe = clip.mediaAssetId.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return File('${_cache.path}${Platform.pathSeparator}$safe.mp3');
  }

  Future<void> play(AudioClip clip) async {
    if (!_cache.existsSync()) _cache.createSync(recursive: true);
    final file = fileFor(clip);
    if (!file.existsSync() || file.lengthSync() != clip.bytes.length) {
      file.writeAsBytesSync(clip.bytes, flush: true);
    }
    await _player.stop();
    await _player.play(DeviceFileSource(file.path, mimeType: clip.mimeType));
  }

  Future<void> dispose() => _player.dispose();
}
