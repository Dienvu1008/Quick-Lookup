import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';

/// A small real pack bundle (catalog.json + SQLite packs) built with the
/// SDK's own sample release and splitter. Used instead of mocks so tests go
/// through the real SDK (testing strategy, section 2).
final class SampleBundle {
  SampleBundle._(this.root, this.packs, this.data);

  final Directory root;
  final Directory packs;
  final Directory data;

  /// The recording in the English audio pack, for `house`.
  static const houseClipId = 'clip_house';

  /// With [audio], an English audio pack with one recording for `house` is
  /// added and listed in the catalog, as the real build does.
  static Future<SampleBundle> create({bool audio = false}) async {
    final root = Directory.systemTemp.createTempSync('ql_sample_');
    final release = File('${root.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    final packs = Directory('${root.path}/packs');
    await splitRelease(
      SplitConfig(
        release: release,
        outputDirectory: packs,
        version: 'sample-1',
        tierAssignment: tiers,
      ),
    );
    if (audio) {
      final pack = await writeAudioPack(
        directory: packs,
        language: LanguageCode('en'),
        version: 'sample-1',
        sourceRelease: 's1',
        clips: [
          AudioPackClip(
            mediaAssetId: houseClipId,
            lexemeId: Sample.houseLexeme,
            bytes: Uint8List.fromList([0xFF, 0xFB, 0x90, 0x00]),
            licenseId: 'CC0-1.0',
            credit: 'Test speaker',
            sourceReference: 'https://commons.wikimedia.org/',
          ),
        ],
      );
      final catalogFile = File('${packs.path}/catalog.json');
      final catalog =
          jsonDecode(catalogFile.readAsStringSync()) as Map<String, Object?>;
      catalog['packs'] = [...catalog['packs']! as List<Object?>, pack.manifest];
      catalogFile.writeAsStringSync(jsonEncode(catalog));
    }
    return SampleBundle._(root, packs, Directory('${root.path}/data'));
  }

  void dispose() {
    try {
      if (root.existsSync()) root.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows keeps a file locked if a failing test left the SDK open;
      // the temp directory is then left for the OS to clean up.
    }
  }
}
