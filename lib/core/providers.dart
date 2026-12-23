import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_info.dart';
import 'sdk/lookup_gateway.dart';
import 'sdk/outcome.dart';
import 'storage/app_paths.dart';

/// Overridden in tests with sample-pack paths.
final appPathsProvider = FutureProvider<AppPaths>((ref) => AppPaths.resolve());

/// The opened dictionary. Disposing the provider closes the SDK.
final gatewayProvider = FutureProvider<Outcome<LookupGateway>>((ref) async {
  final paths = await ref.watch(appPathsProvider.future);
  final outcome = await LookupGateway.open(
    packDirectory: paths.packDirectory,
    dataDirectory: paths.dataDirectory,
    appVersion: AppInfo.appVersion,
  );
  if (outcome case Ready(:final value)) {
    ref.onDispose(value.close);
  }
  return outcome;
});
