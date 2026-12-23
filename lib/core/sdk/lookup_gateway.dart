import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'outcome.dart';

/// What the app knows about the opened dictionary.
final class DictionaryStatus {
  DictionaryStatus({
    required this.packs,
    required this.problems,
    required this.languages,
    required this.openMilliseconds,
  });

  final List<PackInfo> packs;
  final List<BundledPackProblem> problems;
  final List<String> languages;
  final int openMilliseconds;
}

/// The only owner of the [LexiconSdk] instance (ADR 0003). Features talk to
/// services built on this class, never to the SDK directly.
final class LookupGateway {
  LookupGateway._(this._sdk, this.status);

  final LexiconSdk _sdk;
  final DictionaryStatus status;

  /// Opens the packs shipped in [packDirectory] (with their `catalog.json`)
  /// read-only and in place. [dataDirectory] must be writable; it holds the
  /// User Database and the verification state.
  static Future<Outcome<LookupGateway>> open({
    required Directory packDirectory,
    required Directory dataDirectory,
    required String appVersion,
    LexiconSdkBuilder? builder,
  }) async {
    if (!File(
      '${packDirectory.path}${Platform.pathSeparator}catalog.json',
    ).existsSync()) {
      return const Unavailable('no-catalog');
    }
    if (!dataDirectory.existsSync()) {
      dataDirectory.createSync(recursive: true);
    }
    final sep = Platform.pathSeparator;
    final watch = Stopwatch()..start();
    final opened = await (builder ?? LexiconSdkBuilder()).openBundledPacks(
      directory: packDirectory,
      appVersion: appVersion,
      verificationState: File('${dataDirectory.path}${sep}pack_check.json'),
      userDatabase: File('${dataDirectory.path}${sep}user.sqlite'),
    );
    switch (opened) {
      case Success(:final value):
        final status = DictionaryStatus(
          packs: value.packs,
          problems: value.packProblems,
          languages: [for (final l in value.installedLanguages) l.tag]..sort(),
          openMilliseconds: watch.elapsedMilliseconds,
        );
        if (value.packs.isEmpty) {
          await value.close();
          return const Unavailable('no-usable-pack');
        }
        return Ready(LookupGateway._(value, status));
      case Failure(:final error):
        return Failed(error.message);
    }
  }

  Future<void> close() async {
    await _sdk.close();
  }
}
