/// Static facts about this build. `appVersion` must equal the version in
/// pubspec.yaml (without the build number); a test enforces it. The SDK uses
/// it to decide when the bundled packs must be verified again.
abstract final class AppInfo {
  static const appVersion = '0.1.0';
  static const sdkTag = 'sdk-v0.10.0';

  /// On Windows, path_provider builds the user-data folder from the version
  /// resource: %APPDATA%\<CompanyName>\<ProductName>. Changing either value in
  /// windows/runner/Runner.rc moves the data and the user loses saved words.
  /// A test pins both values; change them only together with a migration.
  static const windowsCompanyName = 'Dien Vu';
  static const windowsProductName = 'Quick Lookup Dictionary';
}
