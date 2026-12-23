import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../datasets/pack_delivery.dart';

/// Where the app reads packs and writes its own data.
final class AppPaths {
  const AppPaths({required this.packDirectory, required this.dataDirectory});

  final Directory packDirectory;
  final Directory dataDirectory;

  /// The app's writable data folder. On Windows its name comes from the
  /// version resource (see `AppInfo.windowsCompanyName`).
  static Future<Directory> dataRoot() async {
    final support = await getApplicationSupportDirectory();
    return Directory('${support.path}${Platform.pathSeparator}data');
  }

  static Future<AppPaths> resolve(PackDelivery delivery) async {
    final data = await dataRoot();
    data.createSync(recursive: true);
    return AppPaths(
      packDirectory: await delivery.preparePackDirectory(data),
      dataDirectory: data,
    );
  }
}
