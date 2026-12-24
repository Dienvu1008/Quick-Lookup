import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/datasets/pack_view.dart';
import 'package:quicklookup/core/sdk/lookup_gateway.dart';
import 'package:quicklookup/core/sdk/outcome.dart';

import '../support/sample_packs.dart';

/// The view joins asset-pack folders into one directory the SDK can open.
void main() {
  late SampleBundle bundle;
  late Map<String, Object?> catalog;
  late Directory assetA;
  late Directory assetB;

  bool canLink() {
    final probe = Directory.systemTemp.createTempSync('ql_link_');
    try {
      Link('${probe.path}/l').createSync(probe.path);
      return true;
    } on FileSystemException {
      return false; // Windows without Developer Mode
    } finally {
      probe.deleteSync(recursive: true);
    }
  }

  setUp(() async {
    bundle = await SampleBundle.create(audio: true);
    catalog =
        jsonDecode(File('${bundle.packs.path}/catalog.json').readAsStringSync())
            as Map<String, Object?>;
    // Split the packs over two folders, as two asset packs would.
    assetA = Directory('${bundle.root.path}/asset_a')..createSync();
    assetB = Directory('${bundle.root.path}/asset_b')..createSync();
    for (final e in (catalog['packs']! as List).cast<Map<String, Object?>>()) {
      final f = File('${bundle.packs.path}/${e['file']}');
      final to = (e['packId'] as String).endsWith('-audio') ? assetB : assetA;
      f.renameSync('${to.path}/${e['file']}');
    }
  });
  tearDown(() => bundle.dispose());

  test('links every found pack and writes a catalog of them', () async {
    if (!canLink()) return markTestSkipped('symbolic links not allowed here');
    final view = await buildPackView(
      catalog: catalog,
      sources: [assetA, assetB],
      target: Directory('${bundle.root.path}/view'),
    );
    final all = (catalog['packs']! as List).length;
    expect(view.present, hasLength(all));
    expect(view.absent, isEmpty);
    final written =
        jsonDecode(
              File('${view.directory.path}/catalog.json').readAsStringSync(),
            )
            as Map;
    expect((written['packs'] as List), hasLength(all));
    for (final e in view.directory.listSync().where(
      (e) => e.path.endsWith('.sqlite'),
    )) {
      expect(FileSystemEntity.isLinkSync(e.path), isTrue, reason: e.path);
    }
  });

  test(
    'the SDK opens the view; a missing asset pack is simply absent',
    () async {
      if (!canLink()) return markTestSkipped('symbolic links not allowed here');
      final view = await buildPackView(
        catalog: catalog,
        sources: [assetA],
        target: Directory('${bundle.root.path}/view'),
      );
      expect(view.absent, ['en-audio']);
      final outcome = await LookupGateway.open(
        packDirectory: view.directory,
        dataDirectory: bundle.data,
        appVersion: 'test',
      );
      final gw = (outcome as Ready<LookupGateway>).value;
      addTearDown(gw.close);
      expect(
        gw.status.problems,
        isEmpty,
        reason: 'absent packs are not problems',
      );
      expect(gw.status.packs.map((p) => p.packId), isNot(contains('en-audio')));
    },
  );

  test('rebuilding replaces old links and never deletes real files', () async {
    if (!canLink()) return markTestSkipped('symbolic links not allowed here');
    final target = Directory('${bundle.root.path}/view');
    await buildPackView(
      catalog: catalog,
      sources: [assetA, assetB],
      target: target,
    );
    final real = File('${target.path}/notes.txt')..writeAsStringSync('keep');
    final second = await buildPackView(
      catalog: catalog,
      sources: [assetA],
      target: target,
    );
    expect(second.absent, ['en-audio']);
    expect(real.existsSync(), isTrue);
    final names = target
        .listSync()
        .map((e) => e.uri.pathSegments.last)
        .toList();
    expect(names.where((n) => n.contains('en-audio')), isEmpty);
    // The source files are untouched.
    expect(assetB.listSync(), isNotEmpty);
  });

  test('entries with path separators in the file name are ignored', () async {
    final bad = {
      ...catalog,
      'packs': [
        {'packId': 'x-core', 'file': '../escape.sqlite'},
      ],
    };
    final view = await buildPackView(
      catalog: bad,
      sources: [assetA],
      target: Directory('${bundle.root.path}/view'),
    );
    expect(view.present, isEmpty);
    expect(view.absent, isEmpty);
  });
}
