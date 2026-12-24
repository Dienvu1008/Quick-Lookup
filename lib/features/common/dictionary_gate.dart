import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/datasets/language_rules.dart';
import '../../core/providers.dart';
import '../../core/sdk/lookup_gateway.dart';
import '../../core/sdk/outcome.dart';
import '../../l10n/generated/app_localizations.dart';

/// Shows [builder] once the dictionary is open, and an explained state
/// while it opens, when none is installed, or when it failed.
class DictionaryGate extends ConsumerWidget {
  const DictionaryGate({super.key, required this.builder});

  final Widget Function(BuildContext context, LookupGateway gateway) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final canManage =
        ref.watch(packDeliveryProvider).value?.canManageLanguages ?? false;
    void retry() => ref.invalidate(appPathsProvider);
    Widget padded(Widget child) =>
        Padding(padding: const EdgeInsets.all(24), child: child);
    return ref
        .watch(gatewayProvider)
        .when(
          loading: () => padded(const Preparing()),
          error: (_, _) =>
              padded(ProblemView(text: l.dictionaryFailed, onRetry: retry)),
          data: (outcome) => switch (outcome) {
            Ready(:final value) => builder(context, value),
            Unavailable() => padded(
              ProblemView(
                text: l.noDictionaryInstalled,
                onRetry: retry,
                action: canManage
                    ? FilledButton(
                        key: const Key('empty-open-languages'),
                        onPressed: () => context.push('/languages'),
                        child: Text(l.languagesButton),
                      )
                    : null,
              ),
            ),
            Failed() => padded(
              ProblemView(text: l.dictionaryFailed, onRetry: retry),
            ),
          },
        );
  }
}

class Preparing extends StatelessWidget {
  const Preparing({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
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
}

class ProblemView extends StatelessWidget {
  const ProblemView({super.key, required this.text, this.onRetry, this.action});

  final String text;
  final VoidCallback? onRetry;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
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
}

/// Lists the packs that could not be used, with a repair action: a new
/// download on Android, the Windows repair instructions elsewhere.
class PackProblems extends ConsumerWidget {
  const PackProblems({super.key, required this.gateway});

  final LookupGateway gateway;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final problems = gateway.status.problems;
    if (problems.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final canRepair =
        ref.watch(packDeliveryProvider).value?.canManageLanguages ?? false;
    Future<void> repair() async {
      final messenger = ScaffoldMessenger.of(context);
      messenger.showSnackBar(SnackBar(content: Text(l.repairStarted)));
      final delivery = await ref.read(packDeliveryProvider.future);
      final packs = LanguageRules.repairPacks(problems.map((p) => p.packId));
      try {
        for (final p in packs) {
          await delivery.remove(p);
        }
        await delivery.install(packs);
      } on PlatformException {
        messenger.showSnackBar(SnackBar(content: Text(l.downloadFailed)));
      }
    }

    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.packProblemsTitle,
              key: const Key('pack-problems'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final p in problems)
              Text(l.packProblem(p.packId, p.issue.name)),
            const SizedBox(height: 8),
            if (canRepair)
              FilledButton.icon(
                key: const Key('repair'),
                icon: const Icon(Icons.build),
                label: Text(l.repair),
                onPressed: repair,
              )
            else
              Text(l.repairWindows, key: const Key('repair-windows')),
          ],
        ),
      ),
    );
  }
}
