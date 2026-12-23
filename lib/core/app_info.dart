/// Static facts about this build. `appVersion` must equal the version in
/// pubspec.yaml (without the build number); a test enforces it. The SDK uses
/// it to decide when the bundled packs must be verified again.
abstract final class AppInfo {
  static const appVersion = '0.1.0';
  static const sdkTag = 'sdk-v0.9.0';
}
