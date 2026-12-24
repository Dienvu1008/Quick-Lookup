import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/datasets/pack_delivery.dart';

import '../support/sample_packs.dart';

/// PlayAssetPackDelivery against a fake `ql/packs` channel.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('ql/packs');
  late SampleBundle bundle;
  late List<MethodCall> calls;
  late Map<String, String?> locations;
  late Map<String, Map<String, int>> states;

  setUp(() async {
    bundle = await SampleBundle.create();
    calls = [];
    locations = {};
    states = {};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          switch (call.method) {
            case 'locations':
              return {
                for (final n in (call.arguments as List).cast<String>())
                  n: locations[n],
              };
            case 'states':
              return {
                for (final n in (call.arguments as List).cast<String>())
                  n: states[n] ?? {'status': 8},
              };
            case 'devPackDirectory':
              return null;
            case 'fetch':
              return null;
          }
          return null;
        });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    bundle.dispose();
  });

  PlayAssetPackDelivery delivery() => PlayAssetPackDelivery(
    catalogJson: File('${bundle.packs.path}/catalog.json').readAsStringSync(),
  );

  test('missing fast-follow packs are requested once', () async {
    final view = await delivery().preparePackDirectory(bundle.data);
    final fetch = calls.where((c) => c.method == 'fetch').single;
    expect(fetch.arguments, ['lang_en', 'lang_vi']);
    final catalog =
        jsonDecode(File('${view.path}/catalog.json').readAsStringSync()) as Map;
    expect(catalog['packs'], isEmpty);
  });

  test(
    'fast-follow packs already downloading are not requested again',
    () async {
      states['lang_en'] = {'status': 2};
      states['lang_vi'] = {'status': 2};
      await delivery().preparePackDirectory(bundle.data);
      expect(calls.where((c) => c.method == 'fetch'), isEmpty);
    },
  );

  test('installed packs are linked into the view', () async {
    locations['lang_en'] = bundle.packs.path;
    locations['lang_vi'] = bundle.packs.path;
    final view = await delivery().preparePackDirectory(bundle.data);
    expect(calls.where((c) => c.method == 'fetch'), isEmpty);
    final catalog =
        jsonDecode(File('${view.path}/catalog.json').readAsStringSync()) as Map;
    expect(catalog['packs'], isNotEmpty);
  });

  test('removing a pack announces a change (Play reports none)', () async {
    final d = delivery();
    final seen = <String>[];
    // The platform event channel has no handler in tests; only the local
    // announcement can arrive.
    final sub = d.changes.listen(seen.add, onError: (Object _) {});
    await d.remove('lang_zh');
    await Future<void>.delayed(Duration.zero);
    expect(seen, ['lang_zh']);
    expect(calls.last.method, 'remove');
    await sub.cancel();
  });

  test('a pack that is not in the build is reported as such', () async {
    states['audio_de'] = {'status': -1};
    final s = await delivery().states(['audio_de', 'lang_vi']);
    expect(s['audio_de']!.status, DeliveryStatus.notInBuild);
    expect(s['lang_vi']!.status, DeliveryStatus.notInstalled);
  });
}
