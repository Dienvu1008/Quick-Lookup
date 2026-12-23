import 'dart:convert';
import 'dart:io';

/// Result of [buildPackView].
final class PackView {
  PackView(this.directory, this.present, this.absent);

  /// Directory to open with `openBundledPacks`.
  final Directory directory;

  /// Pack ids whose file was found and linked.
  final List<String> present;

  /// Pack ids of the catalog with no file in any source.
  final List<String> absent;
}

/// Builds one pack directory from several source directories without
/// copying data (spike S3): every pack file of [catalog] found in [sources]
/// is linked into [target], and a `catalog.json` listing only those packs is
/// written next to the links. The pack files themselves are never changed.
///
/// Play Asset Delivery gives each asset pack its own folder, while the SDK
/// opens one directory; this view joins them. Packs not installed are left
/// out of the catalog, so the SDK does not report them as damaged.
Future<PackView> buildPackView({
  required Map<String, Object?> catalog,
  required List<Directory> sources,
  required Directory target,
}) async {
  target.createSync(recursive: true);
  final sep = Platform.pathSeparator;

  // Remove what an earlier view created: links and our catalog. Real files
  // are never deleted.
  for (final e in target.listSync(followLinks: false)) {
    if (FileSystemEntity.isLinkSync(e.path)) {
      Link(e.path).deleteSync();
    }
  }
  final oldCatalog = File('${target.path}${sep}catalog.json');
  if (oldCatalog.existsSync()) oldCatalog.deleteSync();

  final entries = (catalog['packs'] as List<Object?>? ?? const [])
      .whereType<Map<String, Object?>>()
      .toList();
  final kept = <Map<String, Object?>>[];
  final present = <String>[];
  final absent = <String>[];
  for (final entry in entries) {
    final name = entry['file'];
    final id = entry['packId'];
    if (name is! String ||
        id is! String ||
        name.contains('/') ||
        name.contains('\\')) {
      continue;
    }
    File? found;
    for (final dir in sources) {
      final f = File('${dir.path}$sep$name');
      if (f.existsSync()) {
        found = f;
        break;
      }
    }
    if (found == null) {
      absent.add(id);
      continue;
    }
    final linkPath = '${target.path}$sep$name';
    if (File(linkPath).existsSync() && !FileSystemEntity.isLinkSync(linkPath)) {
      // A real copy already sits in the view directory (development push).
    } else {
      Link(linkPath).createSync(found.absolute.path);
    }
    kept.add(entry);
    present.add(id);
  }

  final view = Map<String, Object?>.of(catalog)..['packs'] = kept;
  oldCatalog.writeAsStringSync(jsonEncode(view), flush: true);
  return PackView(target, present, absent);
}
