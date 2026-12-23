import 'dart:io';

import 'package:lexicon_sdk/testing.dart';

/// A small real pack bundle (catalog.json + SQLite packs) built with the
/// SDK's own sample release and splitter. Used instead of mocks so tests go
/// through the real SDK (testing strategy, section 2).
final class SampleBundle {
  SampleBundle._(this.root, this.packs, this.data);

  final Directory root;
  final Directory packs;
  final Directory data;

  static Future<SampleBundle> create() async {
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
    return SampleBundle._(root, packs, Directory('${root.path}/data'));
  }

  void dispose() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  }
}
