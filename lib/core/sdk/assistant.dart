import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'outcome.dart';

/// What the assistant can be asked. Each task has a fixed output schema
/// that the SDK checks before anything reaches the screen (ADR 0012).
enum AssistTask {
  /// Explain a word in the sentence it was found in.
  explainInContext('explain_in_context'),

  /// Translate a sentence into the translation language.
  translateSentence('translate_sentence'),

  /// Name and explain the grammar of a sentence.
  explainGrammar('explain_grammar'),

  /// Write new example sentences for a word.
  examples('generate_examples');

  const AssistTask(this.id);

  /// The SDK's task identifier.
  final String id;

  /// Every task answers `{"text": "...", "notes": ["..."]}`.
  static const JsonSchema outputSchema = {
    'type': 'object',
    'required': ['text'],
    'properties': {
      'text': {'type': 'string', 'minLength': 1, 'maxLength': 4000},
      'notes': {
        'type': 'array',
        'maxItems': 10,
        'items': {'type': 'string', 'maxLength': 500},
      },
    },
  };
}

/// An assistant answer. Always generated and never verified dictionary
/// data; the screen must say so and name the provider.
final class AssistAnswer {
  const AssistAnswer({
    required this.text,
    required this.notes,
    required this.provider,
    required this.model,
    required this.at,
  });
  final String text;
  final List<String> notes;
  final String provider;
  final String model;
  final DateTime at;
  bool get isAiGenerated => true;
}

/// The optional assistant over the SDK's AI engine. The app ships no
/// provider, so [isAvailable] is false and no assistant control is shown.
/// A provider is registered with `LookupGateway.open(aiProvider: ...)`.
final class Assistant {
  Assistant(this._sdk, this._logger);

  final LexiconSdk _sdk;
  final LkpLogger _logger;

  bool get isAvailable =>
      _sdk.capability(SdkCapability.ai) == CapabilityStatus.available;

  /// Runs [task] on [text] (and [context], e.g. the sentence of a word).
  /// `Unavailable` reasons: `no-assistant`, `consent-required` (a cloud
  /// provider without the user's grant), `invalid-answer` (the output did
  /// not match the schema), `timeout`, `provider-failed`.
  Future<Outcome<AssistAnswer>> run(
    AssistTask task,
    String text, {
    String? context,
    String targetLanguage = 'vi',
    Duration timeout = const Duration(seconds: 20),
  }) async {
    if (!isAvailable) return const Unavailable('no-assistant');
    final Result<AiContent, LkpError> r;
    try {
      r = await _sdk
          .generateAi(
            AiRequest(
              task: task.id,
              text: text,
              parameters: {'context': ?context, 'target': targetLanguage},
            ),
            outputSchema: AssistTask.outputSchema,
          )
          .timeout(timeout);
    } on TimeoutException {
      _logger.log(
        LogEvent(
          LogLevel.warning,
          'assistant_timeout',
          context: {'task': task.id},
        ),
      );
      return const Unavailable('timeout');
    }
    switch (r) {
      case Success(:final value):
        final out = value.content! as Map;
        return Ready(
          AssistAnswer(
            text: out['text'] as String,
            notes: [for (final n in (out['notes'] as List?) ?? const []) '$n'],
            provider: value.providerName,
            model: value.modelId,
            at: value.timestamp,
          ),
        );
      case Failure(:final error):
        _logger.log(LogEvent.fromError(error, level: LogLevel.warning));
        return switch (error) {
          ConsentRequiredError() => const Unavailable('consent-required'),
          AiSchemaValidationError() => const Unavailable('invalid-answer'),
          CapabilityUnavailableError() => const Unavailable('no-assistant'),
          _ => const Unavailable('provider-failed'),
        };
    }
  }
}

/// The user's grants and withdrawals of consent for cloud providers, kept
/// in `consent.json` in the data directory. The SDK asks it before any
/// request leaves the device. The latest decision per provider wins.
final class FileConsentStore implements ConsentStore {
  FileConsentStore(this.file);

  final File file;

  static const fileName = 'consent.json';

  Future<Map<String, ConsentRecord>> _read() async {
    try {
      if (!file.existsSync()) return {};
      final json = jsonDecode(await file.readAsString());
      if (json is! Map) return {};
      final out = <String, ConsentRecord>{};
      for (final e in json.entries) {
        final v = e.value;
        if (v is! Map) continue;
        final granted = v['granted'];
        final at = DateTime.tryParse('${v['at']}');
        if (granted is bool && at != null) {
          out['${e.key}'] = ConsentRecord(
            providerName: '${e.key}',
            granted: granted,
            recordedAt: at,
          );
        }
      }
      return out;
    } on FormatException {
      return {};
    } on FileSystemException {
      return {};
    }
  }

  Future<void> _write(String provider, bool granted, DateTime at) async {
    final all = await _read();
    all[provider] = ConsentRecord(
      providerName: provider,
      granted: granted,
      recordedAt: at,
    );
    file.parent.createSync(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      jsonEncode({
        for (final r in all.values)
          r.providerName: {
            'granted': r.granted,
            'at': r.recordedAt.toUtc().toIso8601String(),
          },
      }),
      flush: true,
    );
    await tmp.rename(file.path);
  }

  @override
  Future<bool> hasConsent(String providerName) async =>
      (await _read())[providerName]?.granted ?? false;

  @override
  Future<void> grant(String providerName, DateTime at) =>
      _write(providerName, true, at);

  @override
  Future<void> withdraw(String providerName, DateTime at) =>
      _write(providerName, false, at);

  @override
  Future<ConsentRecord?> recordFor(String providerName) async =>
      (await _read())[providerName];
}
