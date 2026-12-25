import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/views.dart';
import '../../l10n/generated/app_localizations.dart';

final _creditsProvider =
    FutureProvider.autoDispose<
      ({List<CreditView> sources, List<LicenseTextView> texts})?
    >((ref) async {
      final g = await ref.watch(gatewayProvider.future);
      if (g case Ready(:final value)) {
        if (await value.credits() case Ready(value: final c)) return c;
      }
      return null;
    });

/// Credits of the installed packs, built only from the SDK's
/// `dataSources()` (A-14), the CC BY-SA 4.0 statement, and the license page
/// with the texts that must ship in full.
class CreditsScreen extends ConsumerWidget {
  const CreditsScreen({super.key});

  static final _registered = <String>{};

  /// Adds the data license texts to Flutter's license page, once each.
  static void _register(List<LicenseTextView> texts) {
    for (final t in texts) {
      if (!_registered.add(t.title)) continue;
      LicenseRegistry.addLicense(
        () => Stream.value(LicenseEntryWithLineBreaks([t.title], t.text)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final credits = ref.watch(_creditsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.creditsTitle)),
      body: credits.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(24),
          child: Text(l.actionFailed),
        ),
        data: (c) {
          final sources = c?.sources ?? const <CreditView>[];
          if (c != null) _register(c.texts);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SelectableText(
                l.creditsDataStatement,
                key: const Key('cc-by-sa-statement'),
              ),
              if (sources.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(l.noSources, key: const Key('credits-empty')),
                ),
              for (final kind in {for (final s in sources) s.kind}) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 20, bottom: 4),
                  child: Semantics(
                    header: true,
                    child: Text(
                      l.creditKind(kind),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
                for (final s in sources)
                  if (s.kind == kind) _Source(source: s),
              ],
              const Divider(height: 32),
              Text(l.appLicense),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: const Key('open-license-texts'),
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: l.appTitle,
                  ),
                  child: Text(l.licenseTexts),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Source extends StatelessWidget {
  const _Source({required this.source});

  final CreditView source;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = source;
    return Padding(
      key: Key('credit-${s.name}-${s.kind}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.version.isEmpty ? s.name : '${s.name} (${s.version})',
            style: theme.textTheme.bodyLarge,
          ),
          if (s.attribution.isNotEmpty)
            SelectableText(s.attribution, style: theme.textTheme.bodySmall),
          SelectableText(
            [
              l.creditLicense(s.licenseId),
              if (s.licenseUrl.isNotEmpty) s.licenseUrl,
              if (s.sourceUrl.isNotEmpty) s.sourceUrl,
              if (s.packIds.isNotEmpty) l.creditPacks(s.packIds.join(', ')),
            ].join('\n'),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
