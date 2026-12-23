import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/sdk/lookup_gateway.dart';
import '../../core/sdk/outcome.dart';
import '../../l10n/generated/app_localizations.dart';

/// Phase 01 step 1 placeholder: shows whether the dictionary opened.
/// Replaced by the search screen in step 3.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final gateway = ref.watch(gatewayProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.appTitle)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: gateway.when(
          loading: () => _Preparing(l: l),
          error: (e, _) => _Problem(
            text: l.dictionaryFailed,
            onRetry: () => ref.invalidate(gatewayProvider),
            l: l,
          ),
          data: (outcome) => switch (outcome) {
            Ready(:final value) => _StatusView(status: value.status, l: l),
            Unavailable() => _Problem(text: l.noDictionaryInstalled, l: l),
            Failed() => _Problem(
              text: l.dictionaryFailed,
              onRetry: () => ref.invalidate(gatewayProvider),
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
  const _StatusView({required this.status, required this.l});
  final DictionaryStatus status;
  final AppLocalizations l;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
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
          style: Theme.of(context).textTheme.titleMedium,
        ),
        for (final p in status.problems)
          Text(l.packProblem(p.packId, p.issue.name)),
      ],
    ],
  );
}

class _Problem extends StatelessWidget {
  const _Problem({required this.text, required this.l, this.onRetry});
  final String text;
  final AppLocalizations l;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(text, style: Theme.of(context).textTheme.titleMedium),
      if (onRetry != null) ...[
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: Text(l.retry)),
      ],
    ],
  );
}
