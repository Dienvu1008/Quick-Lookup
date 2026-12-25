import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/views.dart';
import '../../l10n/generated/app_localizations.dart';
import '../entry/entry_screen.dart';

/// The entry for text from another app (selection menu, share, link, tile).
/// Other candidates are offered as chips. Back returns to the app the text
/// came from.
class IntakeScreen extends ConsumerStatefulWidget {
  const IntakeScreen({
    super.key,
    required this.text,
    required this.origin,
    this.lang,
  });

  final String text;
  final String origin;
  final String? lang;

  @override
  ConsumerState<IntakeScreen> createState() => _IntakeScreenState();
}

class _IntakeScreenState extends ConsumerState<IntakeScreen> {
  Outcome<LookupView>? _result;
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    _lookUp();
  }

  Future<void> _lookUp() async {
    if (widget.text.isEmpty) {
      setState(() => _result = const Unavailable('empty'));
      return;
    }
    final g = await ref.read(gatewayProvider.future);
    if (!mounted) return;
    if (g case Ready(:final value)) {
      // A link may name a language; only an installed one is used.
      final lang = value.status.languages.contains(widget.lang)
          ? widget.lang
          : null;
      final r = await value.lookupText(widget.text, languageTag: lang);
      if (!mounted) return;
      setState(() => _result = r);
      if (r case Ready(value: final v)) {
        unawaited(
          value.userData.recordLookup(
            lexemeId: v.candidates.first.lexemeId,
            query: v.query,
            language: v.language,
            sentence: widget.text,
            kind: widget.origin,
          ),
        );
      }
    } else {
      setState(() => _result = const Unavailable('no-dictionary'));
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
    ref.read(intakeProvider).toCaller().ignore();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = _result;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              key: const Key('intake-search'),
              tooltip: l.searchInApp,
              icon: const Icon(Icons.search),
              onPressed: () => context.go(
                Uri(path: '/', queryParameters: {'q': widget.text}).toString(),
              ),
            ),
          ],
        ),
        body: switch (r) {
          null => const Center(child: CircularProgressIndicator()),
          Ready(:final value) => _Found(
            view: value,
            selected: _selected,
            onSelect: (i) => setState(() => _selected = i),
          ),
          Unavailable(reason: 'empty') => _Message(l.nothingToLookUp),
          Unavailable(reason: 'no-dictionary') => _Message(
            l.preparingDictionary,
          ),
          _ => _Message(l.noEntryForWord(widget.text)),
        },
      ),
    );
  }
}

class _Found extends StatelessWidget {
  const _Found({
    required this.view,
    required this.selected,
    required this.onSelect,
  });

  final LookupView view;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // The entry shows every part of speech of a lemma, so one chip each.
    final seen = <String>{};
    final candidates = [
      for (final c in view.candidates)
        if (seen.add(c.lemma)) c,
    ];
    final c = candidates[selected.clamp(0, candidates.length - 1)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (candidates.length > 1)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                for (final (i, o) in candidates.take(6).indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('intake-candidate-$i'),
                      label: Text(
                        [
                          o.lemma,
                          if (o.matchKind != 'exactLemma')
                            l.matchKind(o.matchKind),
                        ].join(' · '),
                      ),
                      selected: i == selected,
                      onSelected: (_) => onSelect(i),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: EntryBody(
            key: ValueKey('${view.language}|${c.lemma}'),
            headword: c.lemma,
            language: view.language,
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Text(text, key: const Key('intake-message')),
  );
}
