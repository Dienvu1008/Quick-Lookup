// Verifies that relative links in Markdown files resolve to existing files and
// that "#anchor" fragments match a heading in the target file.
//
// Usage: dart run tool/check_docs_links.dart [root]
// Exit code 1 when any link is broken. No package dependencies.
import 'dart:io';

final _link = RegExp(r'\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)');
final _fence = RegExp(r'^\s*```');

String _slug(String heading) {
  final lower = heading.trim().toLowerCase();
  final cleaned = lower
      .replaceAll(RegExp(r'`'), '')
      .replaceAll(RegExp(r'[^\p{L}\p{N}\s_-]', unicode: true), '')
      .trim()
      .replaceAll(RegExp(r'\s'), '-');
  return cleaned;
}

Set<String> _anchors(File f) {
  final result = <String>{};
  var inFence = false;
  for (final line in f.readAsLinesSync()) {
    if (_fence.hasMatch(line)) {
      inFence = !inFence;
      continue;
    }
    if (inFence) continue;
    final m = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(line);
    if (m != null) result.add(_slug(m.group(2)!));
  }
  return result;
}

void main(List<String> args) {
  final root = Directory(args.isEmpty ? '.' : args.first);
  final files = root
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.md'))
      .where(
        (f) => !f.path.contains(
          '${Platform.pathSeparator}.git${Platform.pathSeparator}',
        ),
      )
      .where(
        (f) => !f.path.contains(
          '${Platform.pathSeparator}.dart_tool${Platform.pathSeparator}',
        ),
      )
      .toList();
  var broken = 0;
  var checked = 0;
  for (final file in files) {
    var inFence = false;
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (_fence.hasMatch(line)) {
        inFence = !inFence;
        continue;
      }
      if (inFence) continue;
      for (final m in _link.allMatches(line)) {
        final target = m.group(1)!;
        if (target.startsWith('http://') ||
            target.startsWith('https://') ||
            target.startsWith('mailto:')) {
          continue;
        }
        checked++;
        final hash = target.indexOf('#');
        final pathPart = hash < 0 ? target : target.substring(0, hash);
        final fragment = hash < 0 ? '' : target.substring(hash + 1);
        final resolved = pathPart.isEmpty
            ? file
            : File.fromUri(file.parent.uri.resolve(pathPart));
        final isDir =
            pathPart.isNotEmpty &&
            Directory.fromUri(file.parent.uri.resolve(pathPart)).existsSync();
        if (!isDir && !resolved.existsSync()) {
          stderr.writeln('${file.path}:${i + 1}: missing target "$target"');
          broken++;
          continue;
        }
        if (fragment.isNotEmpty && !isDir && resolved.path.endsWith('.md')) {
          if (!_anchors(resolved).contains(fragment)) {
            stderr.writeln(
              '${file.path}:${i + 1}: no heading for "#$fragment" in ${resolved.path}',
            );
            broken++;
          }
        }
      }
    }
  }
  stdout.writeln(
    'Checked $checked relative links in ${files.length} files; $broken broken.',
  );
  exit(broken == 0 ? 0 : 1);
}
