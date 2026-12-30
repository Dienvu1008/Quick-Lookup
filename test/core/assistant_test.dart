import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:quicklookup/core/sdk/assistant.dart';
import 'package:quicklookup/core/sdk/lookup_gateway.dart';
import 'package:quicklookup/core/sdk/outcome.dart';

import '../support/sample_packs.dart';

/// A provider that answers from a script; [isCloud] decides whether the
/// SDK asks for consent first.
final class _FakeProvider implements AiProviderAdapter {
  _FakeProvider({required this.isCloud, this.output, this.delay});

  @override
  final bool isCloud;
  final Object? output;
  final Duration? delay;
  final requests = <AiRequest>[];

  @override
  String get providerName => 'fake-ai';

  @override
  Future<AiResponse> request(AiRequest request) async {
    requests.add(request);
    if (delay != null) await Future<void>.delayed(delay!);
    return AiResponse(output: output, modelId: 'fake-1');
  }
}

Future<LookupGateway> _open(
  SampleBundle b, {
  AiProviderAdapter? provider,
}) async =>
    (await LookupGateway.open(
              packDirectory: b.packs,
              dataDirectory: b.data,
              appVersion: 'test',
              aiProvider: provider,
            )
            as Ready<LookupGateway>)
        .value;

void main() {
  late SampleBundle bundle;
  setUp(() async => bundle = await SampleBundle.create());
  tearDown(() => bundle.dispose());

  test('without a provider the assistant is unavailable', () async {
    final gw = await _open(bundle);
    addTearDown(gw.close);
    expect(gw.assistant.isAvailable, isFalse);
    expect(
      await gw.assistant.run(AssistTask.translateSentence, 'Hello.'),
      isA<Unavailable<AssistAnswer>>(),
    );
  });

  test('a cloud provider sends nothing before consent', () async {
    final provider = _FakeProvider(
      isCloud: true,
      output: {'text': 'Xin chào.'},
    );
    final gw = await _open(bundle, provider: provider);
    addTearDown(gw.close);
    expect(gw.assistant.isAvailable, isTrue);
    final r = await gw.assistant.run(AssistTask.translateSentence, 'Hello.');
    expect((r as Unavailable).reason, 'consent-required');
    expect(provider.requests, isEmpty, reason: 'no text left the device');

    // Consent is kept in the data folder.
    final consent = FileConsentStore(
      File('${bundle.data.path}/${FileConsentStore.fileName}'),
    );
    await consent.grant('fake-ai', DateTime.utc(2027, 1, 10));
    final ok = await gw.assistant.run(
      AssistTask.explainInContext,
      'bank',
      context: 'We sat on the bank of the river.',
    );
    final answer = (ok as Ready<AssistAnswer>).value;
    expect(answer.text, 'Xin chào.');
    expect(answer.isAiGenerated, isTrue);
    expect(answer.provider, 'fake-ai');
    expect(answer.model, 'fake-1');
    expect(provider.requests.single.task, 'explain_in_context');
    expect(
      provider.requests.single.parameters['context'],
      'We sat on the bank of the river.',
    );

    await consent.withdraw('fake-ai', DateTime.utc(2027, 1, 11));
    expect(
      ((await gw.assistant.run(AssistTask.examples, 'bank')) as Unavailable)
          .reason,
      'consent-required',
    );
  });

  test('an answer that does not match the schema is refused', () async {
    final gw = await _open(
      bundle,
      provider: _FakeProvider(isCloud: false, output: {'wrong': 1}),
    );
    addTearDown(gw.close);
    final r = await gw.assistant.run(AssistTask.explainGrammar, 'x');
    expect((r as Unavailable).reason, 'invalid-answer');
  });

  test('a slow provider times out', () async {
    final gw = await _open(
      bundle,
      provider: _FakeProvider(
        isCloud: false,
        output: {'text': 'late'},
        delay: const Duration(seconds: 2),
      ),
    );
    addTearDown(gw.close);
    final r = await gw.assistant.run(
      AssistTask.examples,
      'house',
      timeout: const Duration(milliseconds: 100),
    );
    expect((r as Unavailable).reason, 'timeout');
  });

  test(
    'consent records survive a new store; damaged files mean none',
    () async {
      final dir = Directory.systemTemp.createTempSync('ql_consent_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/consent.json');
      final a = FileConsentStore(file);
      expect(await a.hasConsent('p'), isFalse);
      await a.grant('p', DateTime.utc(2027, 1, 1));
      await a.grant('q', DateTime.utc(2027, 1, 1));
      await a.withdraw('q', DateTime.utc(2027, 1, 2));
      final b = FileConsentStore(file);
      expect(await b.hasConsent('p'), isTrue);
      expect(await b.hasConsent('q'), isFalse);
      expect((await b.recordFor('q'))!.recordedAt, DateTime.utc(2027, 1, 2));
      file.writeAsStringSync('{broken');
      expect(await b.hasConsent('p'), isFalse);
    },
  );
}
