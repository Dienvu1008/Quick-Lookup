import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/sdk/lookup_gateway.dart';
import 'package:quicklookup/core/sdk/outcome.dart';

import '../support/sample_packs.dart';

void main() {
  late SampleBundle bundle;

  setUp(() async => bundle = await SampleBundle.create());
  tearDown(() => bundle.dispose());

  test('opens the sample bundle through the real SDK', () async {
    final outcome = await LookupGateway.open(
      packDirectory: bundle.packs,
      dataDirectory: bundle.data,
      appVersion: 'test',
    );
    expect(outcome, isA<Ready<LookupGateway>>());
    final gw = (outcome as Ready<LookupGateway>).value;
    addTearDown(gw.close);
    expect(gw.status.packs, isNotEmpty);
    expect(gw.status.problems, isEmpty);
    expect(gw.status.languages, containsAll(['en', 'vi']));
    expect(File('${bundle.data.path}/user.sqlite').existsSync(), isTrue);
  });

  test('a directory without catalog.json is reported as unavailable', () async {
    final empty = Directory('${bundle.root.path}/empty')..createSync();
    final outcome = await LookupGateway.open(
      packDirectory: empty,
      dataDirectory: bundle.data,
      appVersion: 'test',
    );
    expect(outcome, isA<Unavailable<LookupGateway>>());
    expect((outcome as Unavailable).reason, 'no-catalog');
  });

  test('a missing pack is reported, the rest still opens', () async {
    final catalog =
        jsonDecode(File('${bundle.packs.path}/catalog.json').readAsStringSync())
            as Map;
    final packs = (catalog['packs'] as List).cast<Map<String, Object?>>();
    final dependent = packs.firstWhere(
      (p) => (p['dependsOn'] as List).isNotEmpty,
      orElse: () => packs.last,
    );
    File('${bundle.packs.path}/${dependent['file']}').deleteSync();

    final outcome = await LookupGateway.open(
      packDirectory: bundle.packs,
      dataDirectory: bundle.data,
      appVersion: 'test',
    );
    final gw = (outcome as Ready<LookupGateway>).value;
    addTearDown(gw.close);
    expect(
      gw.status.problems.map((p) => p.packId),
      contains(dependent['packId']),
    );
    expect(
      gw.status.packs.map((p) => p.packId),
      isNot(contains(dependent['packId'])),
    );
  });

  test('a damaged catalog is a failure, not a crash', () async {
    File('${bundle.packs.path}/catalog.json').writeAsStringSync('{not json');
    final outcome = await LookupGateway.open(
      packDirectory: bundle.packs,
      dataDirectory: bundle.data,
      appVersion: 'test',
    );
    expect(outcome, isA<Failed<LookupGateway>>());
  });
}
