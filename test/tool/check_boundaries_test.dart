import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_boundaries.dart';

void main() {
  group('checkSource', () {
    test('accepts the public SDK library in lib/core', () {
      expect(
        checkSource(
          'lib/core/sdk/x.dart',
          "import 'package:lexicon_sdk/lexicon_sdk.dart';",
        ),
        isEmpty,
      );
    });

    test('rejects LKP internal packages anywhere', () {
      for (final pkg in ['lexicon_core', 'lexicon_data', 'drift', 'sqlite3']) {
        final v = checkSource(
          'test/a_test.dart',
          "import 'package:$pkg/$pkg.dart';",
        );
        expect(v, hasLength(1), reason: pkg);
      }
    });

    test('rejects private SDK sources', () {
      expect(
        checkSource(
          'lib/core/x.dart',
          "import 'package:lexicon_sdk/src/lexicon_sdk.dart';",
        ),
        hasLength(1),
      );
    });

    test('allows testing.dart only in tests', () {
      const uri = "import 'package:lexicon_sdk/testing.dart';";
      expect(checkSource('test/a_test.dart', uri), isEmpty);
      expect(checkSource('lib/core/a.dart', uri), hasLength(1));
    });

    test('keeps features behind the gateway', () {
      expect(
        checkSource(
          'lib/features/search/s.dart',
          "import 'package:lexicon_sdk/lexicon_sdk.dart';",
        ),
        hasLength(1),
      );
    });

    test('ignores relative, dart: and other package imports', () {
      expect(
        checkSource('lib/features/a.dart', '''
import 'dart:io';
import '../core/providers.dart';
import 'package:flutter/material.dart';
'''),
        isEmpty,
      );
    });

    test('reports export statements and line numbers', () {
      final v = checkSource(
        'lib/a.dart',
        "\n\nexport 'package:drift/drift.dart';",
      );
      expect(v.single.line, 3);
    });
  });

  test('the repository itself has no violations', () {
    expect(checkTree(Directory.current), isEmpty);
  });
}
