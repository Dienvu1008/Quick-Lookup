import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/providers.dart';
import 'package:quicklookup/core/sdk/lookup_gateway.dart';
import 'package:quicklookup/core/sdk/outcome.dart';
import 'package:quicklookup/core/speech/device_voice.dart';
import 'package:quicklookup/core/storage/app_paths.dart';

import '../support/fakes.dart';
import '../support/sample_packs.dart';

void main() {
  test(
    'opening the dictionary through the providers writes the local log',
    () async {
      final bundle = await SampleBundle.create();
      addTearDown(bundle.dispose);
      final container = ProviderContainer(
        overrides: [
          appPathsProvider.overrideWith(
            (ref) async => AppPaths(
              packDirectory: bundle.packs,
              dataDirectory: bundle.data,
            ),
          ),
          speechSetupProvider.overrideWith(
            (ref) async => SpeechSetup(voice: DeviceVoice(FakeVoiceEngine())),
          ),
        ],
      );
      addTearDown(container.dispose);

      final outcome = await container.read(gatewayProvider.future);
      expect(outcome, isA<Ready<LookupGateway>>());
      final log = File(
        '${bundle.data.path}${Platform.pathSeparator}logs'
        '${Platform.pathSeparator}app.log',
      );
      expect(log.existsSync(), isTrue);
      expect(log.readAsStringSync(), contains('dictionary_opened'));
    },
  );
}
