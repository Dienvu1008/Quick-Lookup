import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/sdk/lookup_gateway.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/views.dart';
import '../../l10n/generated/app_localizations.dart';
import 'entry_screen.dart';

/// Opens the tap-to-lookup sheet for [sentence] in [language].
Future<void> showLookupSheet(
  BuildContext context, {
  required LookupGateway gateway,
  required String sentence,
  required String language,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) =>
      LookupSheet(gateway: gateway, sentence: sentence, language: language),
);

/// The words of a sentence as tappable tokens (multiword expressions are one
/// token); a tap shows the lookup candidates in the sentence's context.
class LookupSheet extends StatefulWidget {
  const LookupSheet({
    super.key,
    required this.gateway,
    required this.sentence,
    required this.language,
  });

  final LookupGateway gateway;
  final String sentence;
  final String language;

  @override
  State<LookupSheet> createState() => _LookupSheetState();
}

class _LookupSheetState extends State<LookupSheet> {
  List<TokenView>? _tokens;
  TokenView? _selected;
  LookupView? _result;
  bool _looking = false;

  @override
  void initState() {
    super.initState();
    widget.gateway.tokenize(widget.sentence, widget.language).then((r) {
      if (!mounted) return;
      setState(
        () => _tokens = switch (r) {
          Ready(:final value) => value,
          _ => const [],
        },
      );
    });
  }

  Future<void> _lookUp(TokenView t) async {
    setState(() {
      _selected = t;
      _looking = true;
    });
    final r = await widget.gateway.lookupToken(
      widget.sentence,
      t,
      widget.language,
    );
    if (!mounted || _selected != t) return;
    setState(() {
      _looking = false;
      _result = switch (r) {
        Ready(:final value) => value,
        _ => LookupView(
          query: t.text,
          language: widget.language,
          candidates: const [],
        ),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tokens = _tokens;
    final result = _result;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.7,
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(l.tapAWord, style: theme.textTheme.bodySmall),
              const SizedBox(height: 8),
              if (tokens == null)
                const LinearProgressIndicator()
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final t in tokens)
                      ChoiceChip(
                        key: Key('token-${t.text}'),
                        label: Text(t.text),
                        selected: _selected == t,
                        onSelected: (_) => _lookUp(t),
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              if (_looking) const LinearProgressIndicator(),
              if (!_looking && result != null)
                if (result.candidates.isEmpty)
                  Text(l.noEntryForWord(result.query))
                else
                  for (final c in result.candidates)
                    ListTile(
                      key: Key('candidate-${c.lemma}'),
                      contentPadding: EdgeInsets.zero,
                      title: Text('${c.lemma} · ${c.partOfSpeech}'),
                      subtitle: c.firstDefinition.isEmpty
                          ? null
                          : Text(
                              c.firstDefinition,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                      trailing: Text(
                        l.matchKind(c.matchKind),
                        style: theme.textTheme.labelSmall,
                      ),
                      onTap: () {
                        unawaited(
                          widget.gateway.userData.recordLookup(
                            lexemeId: c.lexemeId,
                            query: result.query,
                            language: result.language,
                            sentence: widget.sentence,
                            kind: 'example',
                          ),
                        );
                        final router = GoRouter.of(context);
                        Navigator.of(context).pop();
                        router.push(entryPath(result.language, c.lemma));
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
