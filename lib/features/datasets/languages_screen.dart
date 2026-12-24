import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/datasets/language_rules.dart';
import '../../core/datasets/pack_delivery.dart';
import '../../core/providers.dart';
import '../../l10n/generated/app_localizations.dart';

/// Install and remove dictionary languages and their recordings (Android).
class LanguagesScreen extends ConsumerWidget {
  const LanguagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final delivery = ref.watch(packDeliveryProvider).value;
    final states = ref.watch(languageStatesProvider).value ?? const {};
    return Scaffold(
      appBar: AppBar(title: Text(l.languagesTitle)),
      body: delivery == null
          ? const Center(child: CircularProgressIndicator())
          : !delivery.canManageLanguages
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l.languagesNotManaged),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final lang in dictionaryLanguages)
                  _LanguageTile(lang: lang, states: states, delivery: delivery),
                const SizedBox(height: 16),
                Text(
                  l.englishNeeded,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
    );
  }
}

String stateText(AppLocalizations l, DeliveryState? s) => switch (s?.status) {
  DeliveryStatus.installed => l.stateInstalled,
  DeliveryStatus.downloading || DeliveryStatus.transferring =>
    l.stateDownloading(((s!.progress ?? 0) * 100).round()),
  DeliveryStatus.pending => l.statePending,
  DeliveryStatus.waitingForWifi => l.stateWaitingForWifi,
  DeliveryStatus.needsConfirmation => l.stateNeedsConfirmation,
  DeliveryStatus.failed => l.stateFailed,
  DeliveryStatus.notInstalled || DeliveryStatus.canceled => l.stateNotInstalled,
  DeliveryStatus.notInBuild => l.stateNotInBuild,
  _ => l.stateUnknown,
};

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.lang,
    required this.states,
    required this.delivery,
  });
  final LanguagePacks lang;
  final Map<String, DeliveryState> states;
  final PackDelivery delivery;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final main = states[lang.mainAssetPack];
    final audio = states[lang.audioAssetPack];
    final installed = main?.status == DeliveryStatus.installed;
    final audioInstalled = audio?.status == DeliveryStatus.installed;
    final busy = (main?.isBusy ?? false) || (audio?.isBusy ?? false);
    final mainAvailable = main?.status != DeliveryStatus.notInBuild;
    final audioAvailable = audio?.status != DeliveryStatus.notInBuild;
    void snack(String m) =>
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

    Future<void> guarded(Future<void> Function() action) async {
      try {
        await action();
      } on PlatformException {
        snack(l.downloadFailed);
      }
    }

    return Card(
      key: Key('language-${lang.language}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.languageName(lang.language),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(stateText(l, main)),
              ],
            ),
            if (main?.isBusy ?? false)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(value: main!.progress),
              ),
            const SizedBox(height: 8),
            Text('${l.audioLabel}: ${stateText(l, audio)}'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!busy && !installed && mainAvailable)
                  FilledButton(
                    key: Key('install-${lang.language}'),
                    onPressed: () => guarded(
                      () => delivery.install(
                        LanguageRules.packsToInstall(lang.language, states),
                      ),
                    ),
                    child: Text(l.install),
                  ),
                if (!busy && installed && !audioInstalled && audioAvailable)
                  OutlinedButton(
                    key: Key('install-audio-${lang.language}'),
                    onPressed: () =>
                        guarded(() => delivery.install([lang.audioAssetPack])),
                    child: Text('${l.install}: ${l.audioLabel}'),
                  ),
                if (!busy && installed) ...[
                  TextButton(
                    key: Key('remove-${lang.language}'),
                    onPressed: () async {
                      final blocker = LanguageRules.removalBlocker(
                        lang.language,
                        states,
                      );
                      if (blocker != null) {
                        final names = blocker
                            .substring('needed-by:'.length)
                            .split(',')
                            .map(l.languageName)
                            .join(', ');
                        snack(l.englishInUse(names));
                        return;
                      }
                      await guarded(() async {
                        if (audioInstalled) {
                          await delivery.remove(lang.audioAssetPack);
                        }
                        await delivery.remove(lang.mainAssetPack);
                      });
                    },
                    child: Text(l.remove),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
