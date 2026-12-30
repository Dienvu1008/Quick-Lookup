import '../languages/language_registry.dart';
import 'pack_delivery.dart';

/// Rules of the language manager (ADR 0004, OQ-2).
abstract final class LanguageRules {
  /// German and Chinese reach Vietnamese through English senses (indirect
  /// translations), so English is installed with them.
  static final needsEnglish = {
    for (final l in Languages.all)
      if (l.throughEnglish) l.tag,
  };

  static bool isInstalled(
    Map<String, DeliveryState> states,
    String assetPack,
  ) => states[assetPack]?.status == DeliveryStatus.installed;

  /// Asset packs to fetch to install [language] (and its audio).
  static List<String> packsToInstall(
    String language,
    Map<String, DeliveryState> states, {
    bool withAudio = false,
  }) {
    final l = LanguagePacks(language);
    // Play rejects the whole request if one name is not in the build
    // (found on device, 2026-12-24), so such packs are never requested.
    bool wanted(String p) =>
        !isInstalled(states, p) &&
        states[p]?.status != DeliveryStatus.notInBuild;
    return [
      if (wanted(l.mainAssetPack)) l.mainAssetPack,
      if (withAudio && wanted(l.audioAssetPack)) l.audioAssetPack,
      if (needsEnglish.contains(language) && wanted('lang_en')) 'lang_en',
    ];
  }

  /// Why [language] cannot be removed now, or null. English cannot go while
  /// German or Chinese is installed.
  static String? removalBlocker(
    String language,
    Map<String, DeliveryState> states,
  ) {
    if (language != 'en') return null;
    final dependents = [
      for (final l in needsEnglish)
        if (isInstalled(states, 'lang_$l')) l,
    ];
    return dependents.isEmpty ? null : 'needed-by:${dependents.join(',')}';
  }

  /// Asset packs to fetch again for damaged or missing packs, given the pack
  /// ids reported by the SDK.
  static List<String> repairPacks(Iterable<String> problemPackIds) =>
      {for (final id in problemPackIds) assetPackOf(id)}.toList()..sort();

  /// True when the set of installed asset packs differs between two
  /// snapshots, so the pack view and the gateway must be rebuilt.
  static bool installedSetChanged(
    Map<String, DeliveryState>? before,
    Map<String, DeliveryState> after,
  ) {
    Set<String> installed(Map<String, DeliveryState>? m) => {
      for (final e in (m ?? const {}).entries)
        if (e.value.status == DeliveryStatus.installed) e.key,
    };
    final a = installed(before), b = installed(after);
    return a.length != b.length || !a.containsAll(b);
  }
}
