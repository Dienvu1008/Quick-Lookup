import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Where the app reads packs and writes its own data.
final class AppPaths {
  const AppPaths({required this.packDirectory, required this.dataDirectory});

  final Directory packDirectory;
  final Directory dataDirectory;

  /// Development override: `--dart-define=QL_PACK_DIR=...`.
  static const _packDirOverride = String.fromEnvironment('QL_PACK_DIR');

  /// Windows: `packs/` beside the executable (the MSIX install folder, spike
  /// S5). Android: placeholder under app support until the Play Asset
  /// Delivery bridge lands in Phase 01 step 2.
  static Future<AppPaths> resolve() async {
    final support = await getApplicationSupportDirectory();
    final sep = Platform.pathSeparator;
    final Directory packs;
    if (_packDirOverride.isNotEmpty) {
      packs = Directory(_packDirOverride);
    } else if (Platform.isWindows) {
      packs = Directory(
        '${File(Platform.resolvedExecutable).parent.path}${sep}packs',
      );
    } else {
      packs = Directory('${support.path}${sep}packs');
    }
    return AppPaths(
      packDirectory: packs,
      dataDirectory: Directory('${support.path}${sep}data'),
    );
  }
}
