import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/sdk/lookup_gateway.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/views.dart';
import '../../l10n/generated/app_localizations.dart';
import '../common/dictionary_gate.dart';
import '../entry/entry_screen.dart';
import 'reading_text.dart';

/// Reading mode: paste a text, then tap any word to see its meaning in the
/// context of its sentence. Offline; the text is not stored.
class ReadingScreen extends StatelessWidget {
  const ReadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.readingTitle)),
      body: DictionaryGate(
        builder: (context, gateway) =>
            _ReadingBody(key: ValueKey(gateway), gateway: gateway),
      ),
    );
  }
}

class _ReadingBody extends StatefulWidget {
  const _ReadingBody({super.key, required this.gateway});

  final LookupGateway gateway;

  @override
  State<_ReadingBody> createState() => _ReadingBodyState();
}

/// One sentence with its tokens; offsets are relative to the sentence.
final class _Sentence {
  _Sentence(this.text, this.tokens);
  final String text;
  final List<TokenView> tokens;
}

class _ReadingBodyState extends State<_ReadingBody> {
  final _input = TextEditingController();
  String? _language;
  List<_Sentence>? _sentences;
  bool _cut = false;
  bool _preparing = false;
  (int, TokenView)? _selected;
  LookupView? _result;

  /// Vietnamese translations of the candidates, by lexeme id, for the
  /// app's first audience (OQ-2). Loaded after the candidates.
  Map<String, String> _vietnamese = const {};
  bool _looking = false;
  final _recognizers = <TapGestureRecognizer>[];

  List<String> get _installed => widget.gateway.status.languages;

  @override
  void dispose() {
    _input.dispose();
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (text.isEmpty || !mounted) return;
    _input.text = text;
    setState(() => _language = guessLanguage(text, _installed));
  }

  Future<void> _read() async {
    var text = _input.text;
    final language = _language ?? guessLanguage(text, _installed);
    if (text.trim().isEmpty || language == null) return;
    final cut = text.length > readingTextLimit;
    if (cut) text = text.substring(0, readingTextLimit);
    setState(() {
      _preparing = true;
      _language = language;
    });
    final out = <_Sentence>[];
    for (final range in splitSentences(text)) {
      final sentence = range.of(text);
      final tokens = switch (await widget.gateway.tokenize(
        sentence,
        language,
      )) {
        Ready(:final value) => value,
        _ => const <TokenView>[],
      };
      out.add(_Sentence(sentence, tokens));
    }
    if (!mounted) return;
    setState(() {
      _preparing = false;
      _sentences = out;
      _cut = cut;
      _selected = null;
      _result = null;
    });
  }

  void _edit() => setState(() {
    _sentences = null;
    _selected = null;
    _result = null;
  });

  Future<void> _lookUp(int index, TokenView token) async {
    final sentence = _sentences![index];
    setState(() {
      _selected = (index, token);
      _looking = true;
    });
    final r = await widget.gateway.lookupToken(
      sentence.text,
      token,
      _language!,
    );
    if (!mounted || _selected != (index, token)) return;
    final result = switch (r) {
      Ready(:final value) => value,
      _ => LookupView(
        query: token.text,
        language: _language!,
        candidates: const [],
      ),
    };
    setState(() {
      _looking = false;
      _result = result;
      _vietnamese = const {};
    });
    if (result.language == 'vi') return;
    final vi = <String, String>{};
    for (final c in result.candidates.take(5)) {
      final e = await widget.gateway.entry(c.lexemeId, detailed: 0);
      if (e case Ready(:final value)) {
        final words = [
          for (final t in value.generalTranslations)
            if (t.language == 'vi') t.text,
        ];
        if (words.isNotEmpty) vi[c.lexemeId] = words.take(4).join(', ');
      }
    }
    if (!mounted || _selected != (index, token)) return;
    setState(() => _vietnamese = vi);
  }

  void _open(CandidateView c) {
    final (index, _) = _selected!;
    final result = _result!;
    unawaited(
      widget.gateway.userData.recordLookup(
        lexemeId: c.lexemeId,
        query: result.query,
        language: result.language,
        sentence: _sentences![index].text,
        kind: 'reading',
      ),
    );
    context.push(entryPath(result.language, c.lemma));
  }

  @override
  Widget build(BuildContext context) {
    final sentences = _sentences;
    if (sentences == null) return _inputView(context);
    return _readingView(context, sentences);
  }

  Widget _languageChips(AppLocalizations l) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final tag in _installed)
        ChoiceChip(
          key: Key('reading-lang-$tag'),
          label: Text(l.languageName(tag)),
          selected: _language == tag,
          onSelected: (_) => setState(() => _language = tag),
        ),
    ],
  );

  Widget _inputView(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l.readingIntro),
            const SizedBox(height: 12),
            TextField(
              key: const Key('reading-input'),
              controller: _input,
              minLines: 6,
              maxLines: 14,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                hintText: l.readingHint,
                border: const OutlineInputBorder(),
              ),
              onChanged: (text) {
                if (_language == null && text.trim().length > 8) {
                  setState(() => _language = guessLanguage(text, _installed));
                }
              },
            ),
            const SizedBox(height: 12),
            _languageChips(l),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  key: const Key('reading-start'),
                  icon: const Icon(Icons.chrome_reader_mode_outlined),
                  label: Text(l.readingStart),
                  onPressed: _preparing ? null : _read,
                ),
                OutlinedButton.icon(
                  key: const Key('reading-paste'),
                  icon: const Icon(Icons.content_paste),
                  label: Text(l.readingPaste),
                  onPressed: _paste,
                ),
              ],
            ),
            if (_preparing)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: LinearProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _readingView(BuildContext context, List<_Sentence> sentences) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    _disposeRecognizers();
    final base = theme.textTheme.bodyLarge!.copyWith(height: 1.7);
    final highlight = TextStyle(
      backgroundColor: theme.colorScheme.primaryContainer,
      color: theme.colorScheme.onPrimaryContainer,
    );
    final spans = <InlineSpan>[];
    for (var i = 0; i < sentences.length; i++) {
      final s = sentences[i];
      var at = 0;
      for (final t in s.tokens) {
        if (t.start < at || t.end > s.text.length) continue;
        if (t.start > at) {
          spans.add(TextSpan(text: s.text.substring(at, t.start)));
        }
        final recognizer = TapGestureRecognizer()..onTap = () => _lookUp(i, t);
        _recognizers.add(recognizer);
        final selected = _selected == (i, t);
        spans.add(
          TextSpan(
            text: s.text.substring(t.start, t.end),
            recognizer: recognizer,
            mouseCursor: SystemMouseCursors.click,
            style: selected ? highlight : null,
          ),
        );
        at = t.end;
      }
      if (at < s.text.length) spans.add(TextSpan(text: s.text.substring(at)));
      spans.add(const TextSpan(text: ' '));
    }

    final result = _result;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.tapAWord,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      TextButton.icon(
                        key: const Key('reading-edit'),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(l.readingEdit),
                        onPressed: _edit,
                      ),
                    ],
                  ),
                  if (_cut)
                    Text(
                      l.readingCut(readingTextLimit),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  const SizedBox(height: 8),
                  Text.rich(
                    TextSpan(style: base, children: spans),
                    key: const Key('reading-text'),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_looking || result != null)
          Material(
            elevation: 3,
            color: theme.colorScheme.surfaceContainerHigh,
            child: SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.4,
                ),
                child: _looking
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: LinearProgressIndicator(),
                      )
                    : _ResultPanel(
                        result: result!,
                        vietnamese: _vietnamese,
                        onOpen: _open,
                      ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.result,
    required this.vietnamese,
    required this.onOpen,
  });

  final LookupView result;
  final Map<String, String> vietnamese;
  final void Function(CandidateView c) onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (result.candidates.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          l.noEntryForWord(result.query),
          key: const Key('reading-no-entry'),
        ),
      );
    }
    return ListView(
      key: const Key('reading-result'),
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        for (final c in result.candidates)
          ListTile(
            key: Key('reading-candidate-${c.lemma}'),
            title: Text('${c.lemma} · ${c.partOfSpeech}'),
            subtitle: _subtitle(theme, c),
            trailing: Text(
              l.matchKind(c.matchKind),
              style: theme.textTheme.labelSmall,
            ),
            onTap: () => onOpen(c),
          ),
      ],
    );
  }

  Widget? _subtitle(ThemeData theme, CandidateView c) {
    final vi = vietnamese[c.lexemeId];
    if (vi == null && c.firstDefinition.isEmpty) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (vi != null)
          Text(
            vi,
            key: Key('reading-vi-${c.lemma}'),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        if (c.firstDefinition.isNotEmpty)
          Text(c.firstDefinition, maxLines: 2, overflow: TextOverflow.ellipsis),
      ],
    );
  }
}
