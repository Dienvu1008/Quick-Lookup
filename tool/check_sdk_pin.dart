// Verifies that the lexicon_sdk git dependency is pinned to a tag and that the
// tag still points to the commit recorded in pubspec.lock.
//
// Usage: dart run tool/check_sdk_pin.dart <directory containing pubspec.yaml and pubspec.lock>
// Exit codes: 0 ok, 1 mismatch or rule violation, 2 tooling problem.
import 'dart:io';

Never _fail(String message, [int code = 1]) {
  stderr.writeln('check_sdk_pin: $message');
  exit(code);
}

String? _field(String text, String key) {
  final m = RegExp(
    '^\\s*$key:\\s*"?([^"\\r\\n]+)"?\\s*\$',
    multiLine: true,
  ).firstMatch(text);
  return m?.group(1)?.trim();
}

void main(List<String> args) {
  if (args.isEmpty) _fail('usage: check_sdk_pin.dart <dir>', 2);
  final dir = Directory(args.first);
  final pubspec = File('${dir.path}/pubspec.yaml');
  final lock = File('${dir.path}/pubspec.lock');
  if (!pubspec.existsSync() || !lock.existsSync()) {
    _fail(
      'pubspec.yaml or pubspec.lock missing in ${dir.path}; run pub get first',
      2,
    );
  }
  // Windows checkouts may have CRLF line ends; the patterns expect LF.
  final spec = pubspec.readAsStringSync().replaceAll('\r\n', '\n');
  final block = RegExp(
    r'^\s*lexicon_sdk:\s*\n((?:\s{4,}.*\n?)+)',
    multiLine: true,
  ).firstMatch(spec);
  if (block == null) _fail('no lexicon_sdk dependency in pubspec.yaml');
  final body = block.group(1)!;
  final url = _field(body, 'url');
  final ref = _field(body, 'ref');
  if (url == null || ref == null) {
    _fail('lexicon_sdk must be a git dependency with url and ref');
  }
  if (!RegExp(r'^sdk-v\d+\.\d+\.\d+$').hasMatch(ref)) {
    _fail('ref "$ref" is not a release tag of the form sdk-vX.Y.Z');
  }
  // Only lexicon_sdk may come from the LKP repository as a direct dependency.
  final other = RegExp(
    r'^\s{2}(lexicon_core|lexicon_data|lexicon_search|lexicon_interactive_text|learning_engine|speech_engine|ai_engine|import_pipeline|reference_client):',
    multiLine: true,
  );
  if (other.hasMatch(spec.split('dev_dependencies:').first)) {
    _fail(
      'direct dependency on an LKP internal package; depend on lexicon_sdk only',
    );
  }
  final lockText = lock.readAsStringSync().replaceAll('\r\n', '\n');
  final lockBlock = RegExp(
    r'^  lexicon_sdk:\s*\n((?:    .*\n?)+)',
    multiLine: true,
  ).firstMatch(lockText);
  if (lockBlock == null) _fail('lexicon_sdk not found in pubspec.lock');
  final locked = _field(lockBlock.group(1)!, 'resolved-ref');
  if (locked == null) _fail('resolved-ref missing in pubspec.lock');
  final result = Process.runSync('git', [
    'ls-remote',
    url,
    'refs/tags/$ref^{}',
    'refs/tags/$ref',
  ]);
  if (result.exitCode != 0) _fail('git ls-remote failed: ${result.stderr}', 2);
  // Prefer the peeled commit (^{}) of an annotated tag.
  final lines = (result.stdout as String)
      .trim()
      .split('\n')
      .where((l) => l.isNotEmpty)
      .toList();
  if (lines.isEmpty) _fail('tag $ref not found at $url');
  final peeled = lines.where((l) => l.endsWith('^{}')).toList();
  final remote = (peeled.isNotEmpty ? peeled.first : lines.first)
      .split(RegExp(r'\s+'))
      .first;
  if (remote != locked) {
    _fail(
      'tag $ref now points to $remote but pubspec.lock has $locked. Review the SDK change, then run pub get.',
    );
  }
  stdout.writeln('check_sdk_pin: $ref -> $locked (ok)');
}
