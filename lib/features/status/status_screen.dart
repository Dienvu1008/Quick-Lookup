import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/dictionary_gate.dart';

/// Dictionary status: packs ready, languages, and pack problems with repair.
class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.statusButton)),
      body: DictionaryGate(
        builder: (context, gateway) {
          final status = gateway.status;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                l.dictionaryReady(status.packs.length),
                key: const Key('dictionary-ready'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                l.languagesLabel(
                  status.languages.map((c) => l.languageName(c)).join(', '),
                ),
              ),
              const SizedBox(height: 16),
              PackProblems(gateway: gateway),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: const Key('open-credits'),
                  icon: const Icon(Icons.info_outline),
                  label: Text(l.creditsTitle),
                  onPressed: () => context.push('/credits'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
