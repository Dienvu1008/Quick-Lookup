import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:quicklookup/core/logging/app_logger.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ql_log_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('writes one line per event and never the text of a lookup', () {
    final logger = AppLogger(
      file: File('${dir.path}/logs/app.log'),
      clock: () => DateTime.utc(2026, 12, 23, 10),
    );
    logger.info('lookup_done', {'ms': 12, 'query': 'my secret word'});
    final text = File('${dir.path}/logs/app.log').readAsStringSync();
    expect(text, startsWith('2026-12-23T10:00:00.000Z info lookup_done'));
    expect(text, contains('12'));
    expect(text, isNot(contains('my secret word')));
  });

  test('rotates to app.log.1 and keeps at most two files', () {
    final file = File('${dir.path}/app.log');
    final logger = AppLogger(file: file, maxBytes: 200);
    for (var i = 0; i < 30; i++) {
      logger.log(LogEvent(LogLevel.info, 'event_$i'));
    }
    expect(file.lengthSync(), lessThanOrEqualTo(200));
    expect(logger.previous.existsSync(), isTrue);
    expect(dir.listSync(), hasLength(2));
    expect(file.readAsStringSync(), contains('event_29'));
  });
}
