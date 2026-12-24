import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/datasets/language_rules.dart';
import '../../core/providers.dart';
import '../../core/sdk/lookup_gateway.dart';
import '../../core/sdk/outcome.dart';
import '../../l10n/generated/app_localizations.dart';
import '../datasets/languages_screen.dart';

/// Phase 01 placeholder: shows whether the dictionary opened, its problems
/// with a repair action, and a pronunciation check. Replaced by the search
/// screen in step 3.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final gateway = ref.watch(gatewayProvider);
    // A language was installed or removed: rebuild the pack view and reopen.
    ref.listen(languageStatesProvider, (prev, next) {
      final before = prev?.value;
      final after = next.value;
      if (before != null &&
          after != null &&
          LanguageRules.installedSetChanged(before, after)) {
        ref.invalidate(appPathsProvider);
      }
    });
    final canManage =
        ref.watch(packDeliveryProvider).value?.canManageLanguages ?? false;
    void openLanguages() => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const LanguagesScreen()));
    return Scaffold(
      appBar: AppBar(
        title: Text(l.appTitle),
        actions: [
          if (canManage)
            TextButton.icon(
              key: const Key('open-languages'),
              icon: const Icon(Icons.translate),
              label: Text(l.languagesButton),
              onPressed: openLanguages,
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: gateway.when(
          loading: () => _Preparing(l: l),
          error: (e, _) => _Problem(
            text: l.dictionaryFailed,
            onRetry: () => ref.invalidate(appPathsProvider),
            l: l,
          ),
          data: (outcome) => switch (outcome) {
            Ready(:final value) => _StatusView(
              gateway: value,
              l: l,
              canRepair: canManage,
              onRepair: () async {
                final delivery = await ref.read(packDeliveryProvider.future);
                final packs = LanguageRules.repairPacks(
                  value.status.problems.map((p) => p.packId),
                );
                try {
                  for (final p in packs) {
                    await delivery.remove(p);
                  }
                  await delivery.install(packs);
                } on PlatformException {
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(l.downloadFailed)));
                  }
                }
              },
            ),
            Unavailable() => _Problem(
              text: l.noDictionaryInstalled,
              l: l,
              onRetry: () => ref.invalidate(appPathsProvider),
              action: canManage
                  ? FilledButton(
                      key: const Key('empty-open-languages'),
                      onPressed: openLanguages,
                      child: Text(l.languagesButton),
                    )
                  : null,
            ),
            Failed() => _Problem(
              text: l.dictionaryFailed,
              onRetry: () => ref.invalidate(appPathsProvider),
              l: l,
            ),
          },
        ),
      ),
    );
  }
}

class _Preparing extends StatelessWidget {
  const _Preparing({required this.l});
  final AppLocalizations l;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        l.preparingDictionary,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 12),
      const LinearProgressIndicator(),
      const SizedBox(height: 12),
      Text(l.preparingHint),
    ],
  );
}

class _StatusView extends StatelessWidget {
  const _StatusView({
    required this.gateway,
    required this.l,
    required this.canRepair,
    required this.onRepair,
  });
  final LookupGateway gateway;
  final AppLocalizations l;
  final bool canRepair;
  final Future<void> Function() onRepair;
  DictionaryStatus get status => gateway.status;
  @override
  Widget build(BuildContext context) => ListView(
    children: [
      Text(
        l.dictionaryReady(status.packs.length),
        key: const Key('dictionary-ready'),
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 8),
      Text(l.languagesLabel(status.languages.join(', '))),
      if (status.problems.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(
          l.packProblemsTitle,
          key: const Key('pack-problems'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        for (final p in status.problems)
          Text(l.packProblem(p.packId, p.issue.name)),
        const SizedBox(height: 8),
        if (canRepair)
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              key: const Key('repair'),
              icon: const Icon(Icons.build),
              label: Text(l.repair),
              onPressed: () async {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(l.repairStarted)));
                await onRepair();
              },
            ),
          )
        else
          Text(l.repairWindows, key: const Key('repair-windows')),
      ],
      const SizedBox(height: 24),
      _PronunciationCheck(gateway: gateway, languages: status.languages),
    ],
  );
}

/// Temporary manual check of pronunciation (acceptance A-05) until the entry
/// view of step 3 has a pronunciation button.
class _PronunciationCheck extends StatefulWidget {
  const _PronunciationCheck({required this.gateway, required this.languages});
  final LookupGateway gateway;
  final List<String> languages;

  static const samples = {'en': 'house', 'vi': 'nhà', 'de': 'Haus', 'zh': '你好'};

  @override
  State<_PronunciationCheck> createState() => _PronunciationCheckState();
}

class _PronunciationCheckState extends State<_PronunciationCheck> {
  String? _message;

  Future<void> _say(String lang, String word, AppLocalizations l) async {
    final r = await widget.gateway.pronounce(word, lang);
    if (!mounted) return;
    setState(
      () => _message = switch (r) {
        Ready(value: PronunciationSource.recording) => l.playedRecording,
        Ready() => l.playedDeviceVoice,
        Unavailable(reason: 'no-voice') => l.noVoice,
        _ => l.pronunciationFailed,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.pronunciationTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final lang in widget.languages)
              if (_PronunciationCheck.samples[lang] case final word?)
                ActionChip(
                  key: Key('say-$lang'),
                  avatar: const Icon(Icons.volume_up, size: 18),
                  label: Text('$word ($lang)'),
                  onPressed: () => _say(lang, word, l),
                ),
          ],
        ),
        if (_message != null) ...[
          const SizedBox(height: 8),
          Text(_message!, key: const Key('pronunciation-result')),
        ],
      ],
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({
    required this.text,
    required this.l,
    this.onRetry,
    this.action,
  });
  final String text;
  final AppLocalizations l;
  final VoidCallback? onRetry;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(text, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      Wrap(
        spacing: 12,
        children: [
          ?action,
          if (onRetry != null)
            OutlinedButton(onPressed: onRetry, child: Text(l.retry)),
        ],
      ),
    ],
  );
}
