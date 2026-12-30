import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/languages/language_registry.dart';
import '../../core/platform/ocr.dart';
import '../../core/providers.dart';
import '../../core/sdk/lookup_gateway.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/views.dart';
import '../../l10n/generated/app_localizations.dart';
import '../common/dialogs.dart';
import '../common/dictionary_gate.dart';
import '../entry/entry_screen.dart';
import '../vocabulary/user_data_providers.dart';
import 'reading_text.dart';
import 'reading_vocabulary.dart';

/// Reading mode: paste a text, then tap any word to see its meaning in the
/// context of its sentence, or list the passage's words and save them.
/// Offline. The passage lives only in this screen's memory.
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

class _ReadingBody extends ConsumerStatefulWidget {
  const _ReadingBody({super.key, required this.gateway});

  final LookupGateway gateway;

  @override
  ConsumerState<_ReadingBody> createState() => _ReadingBodyState();
}

/// The passage being read, with its sentences.
final class _Passage {
  const _Passage({
    required this.language,
    required this.sentences,
    required this.cut,
    required this.tokenizeFailed,
  });
  final String language;
  final List<PassageSentence> sentences;
  final bool cut;
  final bool tokenizeFailed;
}

class _ReadingBodyState extends ConsumerState<_ReadingBody> {
  final _input = TextEditingController();
  String? _language;
  _Passage? _passage;
  bool _preparing = false;

  /// The image the text came from, shown while the user checks the
  /// recognized text. Memory only; cleared with the text.
  Uint8List? _ocrImage;
  bool _recognizing = false;

  List<String> get _installed => widget.gateway.status.languages;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (text.isEmpty || !mounted) return;
    _input.text = text;
    setState(() => _language = guessLanguage(text, _installed));
  }

  /// Recognizes the text of [image] with the device's OCR in the chosen
  /// language and puts it in the text box for checking.
  Future<void> _recognize(Uint8List? image) async {
    final l = AppLocalizations.of(context);
    if (image == null || !mounted) return;
    final ocr = ref.read(textRecognizerProvider);
    setState(() => _recognizing = true);
    final installed = await ocr.languages();
    final wanted = _language;
    final ocrLanguage = wanted == null
        ? null
        : ocrLanguageFor(wanted, installed);
    final r = await ocr.recognize(image, language: ocrLanguage);
    if (!mounted) return;
    setState(() => _recognizing = false);
    switch (r) {
      case OcrText(:final text) when text.trim().isNotEmpty:
        final reading = ocrTextForReading(text);
        _input.text = reading;
        setState(() {
          _ocrImage = image;
          _language = wanted ?? guessLanguage(reading, _installed);
        });
        if (wanted != null && ocrLanguage == null) {
          showMessage(context, l.ocrNoLanguage(l.languageName(wanted)));
        }
      case OcrText():
        showMessage(context, l.ocrNoText);
      case OcrFailure(reason: 'no-language'):
        showMessage(context, l.ocrNoEngine);
      case OcrFailure(reason: 'bad-image'):
        showMessage(context, l.ocrBadImage);
      case OcrFailure():
        showMessage(context, l.ocrFailed);
    }
  }

  Future<void> _fromFile() async =>
      _recognize(await ref.read(imageFilesProvider).pickImage());

  Future<void> _fromClipboard() async {
    final l = AppLocalizations.of(context);
    final image = await ref.read(textRecognizerProvider).clipboardImage();
    if (!mounted) return;
    if (image == null) {
      showMessage(context, l.ocrNoClipboardImage);
      return;
    }
    await _recognize(image);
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
    final out = <PassageSentence>[];
    var failed = false;
    for (final range in splitSentences(text)) {
      final sentence = range.of(text);
      final r = await widget.gateway.tokenize(sentence, language);
      if (r case Ready(:final value)) {
        out.add(PassageSentence(sentence, value));
      } else {
        failed = true;
        out.add(PassageSentence(sentence, const []));
      }
    }
    if (!mounted) return;
    setState(() {
      _preparing = false;
      _passage = _Passage(
        language: language,
        sentences: out,
        cut: cut,
        tokenizeFailed: failed,
      );
    });
  }

  void _edit() => setState(() => _passage = null);

  @override
  Widget build(BuildContext context) {
    final passage = _passage;
    if (passage == null) return _inputView(context);
    return _PassageView(
      key: ObjectKey(passage),
      gateway: widget.gateway,
      passage: passage,
      onEdit: _edit,
    );
  }

  bool get _busy => _preparing || _recognizing;

  Widget _inputView(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ocr = ref.watch(textRecognizerProvider);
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
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in _installed)
                  ChoiceChip(
                    key: Key('reading-lang-$tag'),
                    label: Text(l.languageName(tag)),
                    selected: _language == tag,
                    // Locked while the text is prepared, so that tokens and
                    // lookups use the same language.
                    onSelected: _preparing
                        ? null
                        : (_) => setState(() => _language = tag),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  key: const Key('reading-start'),
                  icon: const Icon(Icons.chrome_reader_mode_outlined),
                  label: Text(l.readingStart),
                  onPressed: _busy ? null : _read,
                ),
                OutlinedButton.icon(
                  key: const Key('reading-paste'),
                  icon: const Icon(Icons.content_paste),
                  label: Text(l.readingPaste),
                  onPressed: _preparing ? null : _paste,
                ),
                if (ocr.isSupported) ...[
                  OutlinedButton.icon(
                    key: const Key('reading-ocr-file'),
                    icon: const Icon(Icons.image_outlined),
                    label: Text(l.ocrFromFile),
                    onPressed: _busy ? null : _fromFile,
                  ),
                  OutlinedButton.icon(
                    key: const Key('reading-ocr-clipboard'),
                    icon: const Icon(Icons.content_paste_search),
                    label: Text(l.ocrFromClipboard),
                    onPressed: _busy ? null : _fromClipboard,
                  ),
                ],
              ],
            ),
            if (_recognizing)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.ocrWorking),
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(),
                  ],
                ),
              ),
            if (_ocrImage != null && !_recognizing)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Card(
                  key: const Key('reading-ocr-preview'),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 160,
                            maxHeight: 120,
                          ),
                          child: Image.memory(
                            _ocrImage!,
                            fit: BoxFit.contain,
                            semanticLabel: l.ocrImageLabel,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(l.ocrCheckText)),
                        IconButton(
                          key: const Key('reading-ocr-clear'),
                          tooltip: l.ocrClear,
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() {
                            _ocrImage = null;
                            _input.clear();
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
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
}

/// The passage in two tabs: the text with tap-to-lookup, and its words.
/// The passage stays while the user switches tabs or opens an entry.
class _PassageView extends StatefulWidget {
  const _PassageView({
    super.key,
    required this.gateway,
    required this.passage,
    required this.onEdit,
  });

  final LookupGateway gateway;
  final _Passage passage;
  final VoidCallback onEdit;

  @override
  State<_PassageView> createState() => _PassageViewState();
}

class _PassageViewState extends State<_PassageView> {
  (int, TokenView)? _selected;
  LookupView? _result;
  Map<String, String> _vietnamese = const {};
  bool _looking = false;
  late final List<PassageWord> _words = passageWords(widget.passage.sentences);

  /// Words already looked up in the Words tab, by key; kept across tabs.
  final Map<String, ResolvedWord> _resolved = {};

  _Passage get _p => widget.passage;

  Future<void> _lookUp(int index, TokenView token) async {
    final sentence = _p.sentences[index];
    setState(() {
      _selected = (index, token);
      _looking = true;
    });
    final r = await widget.gateway.lookupToken(
      sentence.text,
      token,
      _p.language,
    );
    if (!mounted || _selected != (index, token)) return;
    final result = switch (r) {
      Ready(:final value) => value,
      _ => LookupView(
        query: token.text,
        language: _p.language,
        candidates: const [],
      ),
    };
    setState(() {
      _looking = false;
      _result = result;
      _vietnamese = const {};
    });
    if (result.language == Languages.translationTarget) return;
    final vi = <String, String>{};
    for (final c in result.candidates.take(5)) {
      final e = await widget.gateway.entry(c.lexemeId, detailed: 0);
      if (e case Ready(:final value)) {
        final words = [
          for (final t in value.generalTranslations)
            if (t.language == Languages.translationTarget) t.text,
        ];
        if (words.isNotEmpty) vi[c.lexemeId] = words.take(4).join(', ');
      }
    }
    if (!mounted || _selected != (index, token)) return;
    setState(() => _vietnamese = vi);
  }

  void _open(String lexemeId, String lemma, String query, String sentence) {
    // History keeps the word and its sentence, like every lookup from a
    // sentence; nothing is kept while history is off.
    unawaited(
      widget.gateway.userData
          .recordLookup(
            lexemeId: lexemeId,
            query: query,
            language: _p.language,
            sentence: sentence,
            kind: 'reading',
          )
          .catchError((Object _) {}),
    );
    context.push(entryPath(_p.language, lemma));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TabBar(
                  tabs: [
                    Tab(
                      key: const Key('reading-tab-text'),
                      text: l.readingTextTab,
                    ),
                    Tab(
                      key: const Key('reading-tab-words'),
                      text: l.readingWordsTab(_words.length),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                key: const Key('reading-edit'),
                icon: const Icon(Icons.edit_outlined),
                label: Text(l.readingEdit),
                onPressed: widget.onEdit,
              ),
              const SizedBox(width: 8),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _textTab(context),
                _WordList(
                  gateway: widget.gateway,
                  sentences: _p.sentences,
                  language: _p.language,
                  words: _words,
                  resolved: _resolved,
                  onOpen: (r) =>
                      _open(r.lexemeId!, r.lemma!, r.word.text, r.sentence),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _textTab(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final result = _result;
    final selected = _selected;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(l.tapAWord, style: theme.textTheme.bodySmall),
                  if (_p.cut)
                    Text(
                      l.readingCut(readingTextLimit),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  if (_p.tokenizeFailed)
                    Text(
                      l.readingTokenizeFailed,
                      key: const Key('reading-tokenize-failed'),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  const SizedBox(height: 8),
                  Wrap(
                    key: const Key('reading-text'),
                    children: [
                      for (var i = 0; i < _p.sentences.length; i++)
                        _SentenceText(
                          sentence: _p.sentences[i],
                          selected: selected?.$1 == i ? selected!.$2 : null,
                          onTap: (t) => _lookUp(i, t),
                        ),
                    ],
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
                        onOpen: (c) => _open(
                          c.lexemeId,
                          c.lemma,
                          result.query,
                          _p.sentences[selected!.$1].text,
                        ),
                      ),
              ),
            ),
          ),
      ],
    );
  }
}

/// One sentence as text with a tappable span per token. Owns its gesture
/// recognizers, so they live as long as the sentence is shown, not one
/// build. Keyboard users get the same words in the Words tab.
class _SentenceText extends StatefulWidget {
  const _SentenceText({
    required this.sentence,
    required this.selected,
    required this.onTap,
  });

  final PassageSentence sentence;
  final TokenView? selected;
  final void Function(TokenView t) onTap;

  @override
  State<_SentenceText> createState() => _SentenceTextState();
}

class _SentenceTextState extends State<_SentenceText> {
  late final List<TapGestureRecognizer> _recognizers = [
    for (final t in widget.sentence.tokens)
      TapGestureRecognizer()..onTap = () => widget.onTap(t),
  ];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = widget.sentence;
    final highlight = TextStyle(
      backgroundColor: theme.colorScheme.primaryContainer,
      color: theme.colorScheme.onPrimaryContainer,
    );
    final spans = <InlineSpan>[];
    var at = 0;
    for (var k = 0; k < s.tokens.length; k++) {
      final t = s.tokens[k];
      if (t.start < at || t.end > s.text.length) continue;
      if (t.start > at) {
        spans.add(TextSpan(text: s.text.substring(at, t.start)));
      }
      spans.add(
        TextSpan(
          text: s.text.substring(t.start, t.end),
          recognizer: _recognizers[k],
          mouseCursor: SystemMouseCursors.click,
          style: widget.selected == t ? highlight : null,
        ),
      );
      at = t.end;
    }
    if (at < s.text.length) spans.add(TextSpan(text: s.text.substring(at)));
    spans.add(const TextSpan(text: ' '));
    return Text.rich(
      TextSpan(
        style: theme.textTheme.bodyLarge!.copyWith(height: 1.7),
        children: spans,
      ),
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
            subtitle: _Meaning(
              vietnamese: vietnamese[c.lexemeId],
              definition: c.firstDefinition,
              viKey: Key('reading-vi-${c.lemma}'),
            ),
            trailing: Text(
              l.matchKind(c.matchKind),
              style: theme.textTheme.labelSmall,
            ),
            onTap: () => onOpen(c),
          ),
      ],
    );
  }
}

/// Vietnamese translation (bold) above the definition.
class _Meaning extends StatelessWidget {
  const _Meaning({this.vietnamese, this.definition, this.viKey});

  final String? vietnamese;
  final String? definition;
  final Key? viKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (vietnamese != null)
          Text(
            vietnamese!,
            key: viKey,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        if ((definition ?? '').isNotEmpty)
          Text(definition!, maxLines: 2, overflow: TextOverflow.ellipsis),
      ],
    );
  }
}

enum _WordFilter { all, unsaved, saved, notFound }

/// The words of the passage, looked up one after the other, with filters,
/// selection and saving to a collection.
class _WordList extends ConsumerStatefulWidget {
  const _WordList({
    required this.gateway,
    required this.sentences,
    required this.language,
    required this.words,
    required this.resolved,
    required this.onOpen,
  });

  final LookupGateway gateway;
  final List<PassageSentence> sentences;
  final String language;
  final List<PassageWord> words;
  final Map<String, ResolvedWord> resolved;
  final void Function(ResolvedWord r) onOpen;

  @override
  ConsumerState<_WordList> createState() => _WordListState();
}

class _WordListState extends ConsumerState<_WordList>
    with AutomaticKeepAliveClientMixin {
  final _filterText = TextEditingController();
  _WordFilter _filter = _WordFilter.all;
  final Set<String> _checked = {};
  bool _saving = false;
  bool _stopped = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    unawaited(_resolveAll());
  }

  @override
  void dispose() {
    _stopped = true;
    _filterText.dispose();
    super.dispose();
  }

  Future<void> _resolveAll() async {
    for (final w in widget.words) {
      if (_stopped) return;
      if (widget.resolved.containsKey(w.key)) continue;
      final r = await resolvePassageWord(
        widget.gateway,
        widget.sentences,
        w,
        widget.language,
      );
      if (_stopped) return;
      setState(() => widget.resolved[w.key] = r);
    }
  }

  /// Lexeme ids of the saved words whose entry is installed.
  Set<String> _savedLexemes() => {
    for (final i in ref.watch(savedItemsProvider).value ?? <SavedItemView>[])
      if (i.location != null) i.location!.lexemeId,
  };

  bool _matches(ResolvedWord? r, PassageWord w, Set<String> saved) {
    final q = _filterText.text.trim().toLowerCase();
    if (q.isNotEmpty &&
        !w.key.contains(q) &&
        !(r?.lemma?.toLowerCase().contains(q) ?? false)) {
      return false;
    }
    return switch (_filter) {
      _WordFilter.all => true,
      _WordFilter.notFound => r != null && !r.found,
      _WordFilter.saved => r != null && saved.contains(r.lexemeId),
      _WordFilter.unsaved =>
        r != null && r.savable && !saved.contains(r.lexemeId),
    };
  }

  /// Saves [targets] (one sense each), optionally into a collection the
  /// user picks. Words already saved are counted, not saved again.
  Future<void> _save(List<ResolvedWord> targets) async {
    final l = AppLocalizations.of(context);
    final u = await ref.read(userDataProvider.future);
    if (u == null || !mounted || targets.isEmpty) return;
    final pick = await _pickCollection(context, ref);
    if (pick == null || !mounted) return;
    setState(() => _saving = true);
    String? collectionId = pick.id;
    if (pick.newName != null) {
      collectionId = switch (await u.createCollection(pick.newName!)) {
        Ready(:final value) => value,
        _ => null,
      };
    }
    final saved = _savedLexemes();
    var done = 0, already = 0, unavailable = 0;
    final seen = <String>{};
    for (final r in targets) {
      if (!r.savable || !seen.add(r.senseId!)) {
        if (!r.savable) unavailable++;
        continue;
      }
      final wasSaved = saved.contains(r.lexemeId);
      final s = await u.save(r.senseId!);
      if (s case Ready(:final value)) {
        if (wasSaved) {
          already++;
        } else {
          done++;
        }
        if (collectionId != null) {
          await u.setInCollection(value, collectionId, member: true);
        }
      } else {
        unavailable++;
      }
    }
    if (!mounted) return;
    refreshUserData(ref);
    setState(() {
      _saving = false;
      _checked.clear();
    });
    showMessage(context, l.readingSaved(done, already, unavailable));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final saved = _savedLexemes();
    final total = widget.words.length;
    final done = widget.words.where((w) => widget.resolved.containsKey(w.key));
    final visible = [
      for (final w in widget.words)
        if (_matches(widget.resolved[w.key], w, saved)) w,
    ];
    final unsavedAll = [
      for (final w in widget.words)
        if (widget.resolved[w.key] case final r?)
          if (r.savable && !saved.contains(r.lexemeId)) r,
    ];
    final checked = [
      for (final w in widget.words)
        if (_checked.contains(w.key)) ?widget.resolved[w.key],
    ];
    if (total == 0) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(l.readingNoWords),
      );
    }
    return Column(
      children: [
        if (done.length < total)
          LinearProgressIndicator(
            key: const Key('reading-words-progress'),
            value: done.length / total,
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            key: const Key('reading-words-filter'),
            controller: _filterText,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.filter_list),
              hintText: l.readingFilterHint,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (f, label) in [
                (_WordFilter.all, l.readingFilterAll),
                (_WordFilter.unsaved, l.readingFilterNew),
                (_WordFilter.saved, l.readingFilterSaved),
                (_WordFilter.notFound, l.readingFilterNotFound),
              ])
                ChoiceChip(
                  key: Key('reading-filter-${f.name}'),
                  label: Text(label),
                  selected: _filter == f,
                  onSelected: (_) => setState(() => _filter = f),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                key: const Key('reading-save-selected'),
                icon: const Icon(Icons.bookmark_add_outlined),
                label: Text(l.readingSaveSelected(checked.length)),
                onPressed: _saving || checked.isEmpty
                    ? null
                    : () => _save(checked),
              ),
              OutlinedButton.icon(
                key: const Key('reading-save-all'),
                icon: const Icon(Icons.library_add_outlined),
                label: Text(l.readingSaveAllNew(unsavedAll.length)),
                onPressed: _saving || unsavedAll.isEmpty
                    ? null
                    : () => _save(unsavedAll),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: ListView.builder(
            itemCount: visible.length,
            itemBuilder: (context, i) {
              final w = visible[i];
              final r = widget.resolved[w.key];
              final isSaved = r != null && saved.contains(r.lexemeId);
              return CheckboxListTile(
                key: Key('reading-word-${w.key}'),
                controlAffinity: ListTileControlAffinity.leading,
                value: isSaved || _checked.contains(w.key),
                onChanged: r == null || !r.savable || isSaved
                    ? null
                    : (v) => setState(
                        () => v == true
                            ? _checked.add(w.key)
                            : _checked.remove(w.key),
                      ),
                title: Text(
                  r?.lemma != null && r!.lemma!.toLowerCase() != w.key
                      ? '${w.text} → ${r.lemma}'
                      : w.text,
                ),
                subtitle: r == null
                    ? Text(l.readingLooking)
                    : !r.found
                    ? Text(
                        l.readingNotFound,
                        key: Key('reading-not-found-${w.key}'),
                        style: TextStyle(color: theme.colorScheme.outline),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Meaning(
                            vietnamese: r.vietnamese,
                            definition: r.definition,
                          ),
                          Text(
                            r.sentence,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                secondary: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSaved)
                      Tooltip(
                        message: l.readingAlreadySaved,
                        child: Icon(
                          Icons.bookmark,
                          key: Key('reading-saved-${w.key}'),
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    if (w.count > 1)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(
                          '×${w.count}',
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                    if (r != null && r.found)
                      IconButton(
                        tooltip: l.openEntry,
                        icon: const Icon(Icons.open_in_new),
                        onPressed: () => widget.onOpen(r),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The user's choice of a collection for saved words: none, an existing one
/// ([id]), or a new one ([newName]). Null when cancelled.
typedef _CollectionPick = ({String? id, String? newName});

Future<_CollectionPick?> _pickCollection(
  BuildContext context,
  WidgetRef ref,
) async {
  final l = AppLocalizations.of(context);
  final collections =
      ref.read(collectionsProvider).value ?? const <CollectionView>[];
  final choice = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l.readingSaveTo),
      children: [
        SimpleDialogOption(
          key: const Key('pick-none'),
          onPressed: () => Navigator.pop(context, ''),
          child: Text(l.readingNoCollection),
        ),
        for (final c in collections)
          SimpleDialogOption(
            key: Key('pick-${c.name}'),
            onPressed: () => Navigator.pop(context, c.id),
            child: Text(c.name),
          ),
        SimpleDialogOption(
          key: const Key('pick-new'),
          onPressed: () => Navigator.pop(context, '\u0000new'),
          child: Text(l.readingNewCollection),
        ),
      ],
    ),
  );
  if (choice == null || !context.mounted) return null;
  if (choice == '') return (id: null, newName: null);
  if (choice != '\u0000new') return (id: choice, newName: null);
  final name = await askText(
    context,
    title: l.readingNewCollection,
    action: l.create,
  );
  if (name == null || name.trim().isEmpty) return null;
  return (id: null, newName: name.trim());
}
