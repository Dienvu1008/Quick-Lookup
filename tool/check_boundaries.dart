// Enforces the LKP boundary of ADR 0001/0002 on the application source:
//  - no import of LKP internal packages, Drift or sqlite3;
//  - from lexicon_sdk only the public libraries; `testing.dart` only in test/;
//  - lexicon_sdk is imported only under lib/core/ (the SDK gateway), test/
//    and tool/, so features go through the gateway (ADR 0003).
//
// Usage: dart run tool/check_boundaries.dart [root]   (exit 1 on violations)
import 'dart:io';

const _forbiddenPackages = {
  'lexicon_core',
  'lexicon_data',
  'lexicon_search',
  'lexicon_interactive_text',
  'learning_engine',
  'speech_engine',
  'ai_engine',
  'import_pipeline',
  'reference_client',
  'drift',
  'sqlite3',
};

const _sdkPublic = {
  'package:lexicon_sdk/lexicon_sdk.dart',
  'package:lexicon_sdk/licenses.dart',
  'package:lexicon_sdk/testing.dart',
};

final _import = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''');

/// One rule violation, with a 1-based line number.
final class Violation {
  Violation(this.path, this.line, this.uri, this.reason);
  final String path;
  final int line;
  final String uri;
  final String reason;
  @override
  String toString() => '$path:$line: $uri ($reason)';
}

/// Checks one file. [relativePath] uses forward slashes, e.g. `lib/app.dart`.
List<Violation> checkSource(String relativePath, String source) {
  final out = <Violation>[];
  final isTest =
      relativePath.startsWith('test/') ||
      relativePath.startsWith('integration_test/');
  final mayUseSdk =
      isTest ||
      relativePath.startsWith('lib/core/') ||
      relativePath.startsWith('tool/');
  final lines = source.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final m = _import.firstMatch(lines[i]);
    if (m == null) continue;
    final uri = m.group(1)!;
    if (!uri.startsWith('package:')) continue;
    final pkg = uri.substring('package:'.length).split('/').first;
    if (_forbiddenPackages.contains(pkg)) {
      out.add(
        Violation(
          relativePath,
          i + 1,
          uri,
          'LKP internals and database packages are off limits; use lexicon_sdk',
        ),
      );
    } else if (pkg == 'lexicon_sdk') {
      if (!_sdkPublic.contains(uri)) {
        out.add(
          Violation(
            relativePath,
            i + 1,
            uri,
            'only the public lexicon_sdk libraries may be imported',
          ),
        );
      } else if (uri.endsWith('/testing.dart') && !isTest) {
        out.add(
          Violation(relativePath, i + 1, uri, 'testing.dart is for tests only'),
        );
      } else if (!mayUseSdk) {
        out.add(
          Violation(
            relativePath,
            i + 1,
            uri,
            'features use the gateway in lib/core/, not the SDK directly',
          ),
        );
      }
    }
  }
  return out;
}

/// Checks lib/, test/, integration_test/ and tool/ under [root].
List<Violation> checkTree(Directory root) {
  final out = <Violation>[];
  for (final top in ['lib', 'test', 'integration_test', 'tool']) {
    final dir = Directory('${root.path}/$top');
    if (!dir.existsSync()) continue;
    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final rel = f.path
          .substring(root.path.length)
          .replaceAll('\\', '/')
          .replaceFirst(RegExp('^/'), '');
      if (rel.startsWith('lib/l10n/generated/')) continue;
      out.addAll(checkSource(rel, f.readAsStringSync()));
    }
  }
  return out;
}

void main(List<String> args) {
  final root = Directory(args.isEmpty ? '.' : args.first);
  final violations = checkTree(root);
  for (final v in violations) {
    stderr.writeln(v);
  }
  stdout.writeln('check_boundaries: ${violations.length} violation(s)');
  exit(violations.isEmpty ? 0 : 1);
}
