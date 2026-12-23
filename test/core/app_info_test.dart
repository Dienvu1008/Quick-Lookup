import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quicklookup/core/app_info.dart';

void main() {
  test('AppInfo.appVersion equals the pubspec version', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final m = RegExp(r'^version:\s*(\S+)', multiLine: true).firstMatch(pubspec);
    expect(m, isNotNull);
    expect(m!.group(1)!.split('+').first, AppInfo.appVersion);
  });

  test('the Windows data folder identity in Runner.rc is pinned', () {
    // path_provider derives %APPDATA%\<CompanyName>\<ProductName> from these.
    final rc = File('windows/runner/Runner.rc').readAsStringSync();
    expect(
      rc,
      contains('VALUE "CompanyName", "${AppInfo.windowsCompanyName}"'),
    );
    expect(
      rc,
      contains('VALUE "ProductName", "${AppInfo.windowsProductName}"'),
    );
  });

  test('AppInfo.sdkTag equals the lexicon_sdk ref in pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('ref: ${AppInfo.sdkTag}'));
  });
}
