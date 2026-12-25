import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/providers.dart';
import '../../core/sdk/lookup_gateway.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/views.dart';
import '../../l10n/generated/app_localizations.dart';
import '../common/dialogs.dart';
import '../common/dictionary_gate.dart';
import '../vocabulary/user_data_providers.dart';
import 'lookup_sheet.dart';

/// Route of the entry screen for [headword] in [language].
String entryPath(String language, String headword) =>
    '/entry/$language/${Uri.encodeComponent(headword)}';

/// Every entry of one headword; reloads when the dictionary reopens.
final headwordProvider = FutureProvider.autoDispose
    .family<Outcome<HeadwordView>, ({String headword, String language})>((
      ref,
      key,
    ) async {
      final gateway = await ref.watch(gatewayProvider.future);
      return switch (gateway) {
        Ready(:final value) => value.headword(key.headword, key.language),
        Unavailable(:final reason) => Unavailable(reason),
        Failed(:final message) => Failed(message),
      };
    });

class EntryScreen extends ConsumerWidget {
  const EntryScreen({
    super.key,
    required this.headword,
    required this.language,
  });

  final String headword;
  final String language;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(headword)),
    body: EntryBody(headword: headword, language: language),
  );
}

/// Every entry of [headword] in [language], without the app bar; also shown
/// by the screen for text from other apps.
class EntryBody extends ConsumerWidget {
  const EntryBody({super.key, required this.headword, required this.language});

  final String headword;
  final String language;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final view = ref.watch(
      headwordProvider((headword: headword, language: language)),
    );
    return DictionaryGate(
      builder: (context, gateway) => view.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _Message(l.entryNotFound),
        data: (outcome) => switch (outcome) {
          Ready(:final value) => _EntryList(gateway: gateway, view: value),
          _ => _Message(l.entryNotFound),
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Text(text, key: const Key('entry-message')),
  );
}

class _EntryList extends StatelessWidget {
  const _EntryList({required this.gateway, required this.view});

  final LookupGateway gateway;
  final HeadwordView view;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final main = view.entries.first;
    final others = view.entries.skip(1).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _Header(gateway: gateway, entry: main),
        _MainEntry(gateway: gateway, entry: main),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(l.otherEntriesTitle, style: theme.textTheme.titleMedium),
          for (final e in others)
            ExpansionTile(
              key: Key('other-${e.lexemeId}'),
              tilePadding: EdgeInsets.zero,
              title: Text('${e.headword} · ${e.partOfSpeech}'),
              children: [
                for (final (i, s) in e.senses.indexed)
                  _Definition(index: i + 1, sense: s),
              ],
            ),
        ],
        if (main.sourceName.isNotEmpty) ...[
          const Divider(height: 32),
          Text(
            l.sourceLabel(main.sourceName, main.sourceLicense),
            key: const Key('entry-source'),
            style: theme.textTheme.bodySmall,
          ),
          if (main.sourceText.isNotEmpty)
            Text(main.sourceText, style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.gateway, required this.entry});

  final LookupGateway gateway;
  final EntryView entry;

  Future<void> _pronounce(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final r = await gateway.pronounce(entry.headword, entry.language);
    final text = switch (r) {
      Ready(value: PronunciationSource.recording) => l.playedRecording,
      Ready() => l.playedDeviceVoice,
      Unavailable(reason: 'no-voice') => l.noVoice,
      _ => l.pronunciationFailed,
    };
    messenger
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text, key: const Key('pronunciation-result'))),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final ipa = entry.pronunciations.take(3).toList();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(
                entry.headword,
                style: theme.textTheme.headlineMedium,
              ),
              Text(
                '${l.languageName(entry.language)} · ${entry.partOfSpeech}',
                style: theme.textTheme.labelLarge,
              ),
              if (ipa.isNotEmpty)
                Text(
                  ipa
                      .map(
                        (p) => p.region == null || p.region!.isEmpty
                            ? p.ipa
                            : '${p.ipa} (${p.region})',
                      )
                      .join('   '),
                  key: const Key('entry-ipa'),
                ),
              Text(
                l.recordings(entry.recordingCount),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          key: const Key('pronounce'),
          tooltip: l.pronounce,
          icon: const Icon(Icons.volume_up),
          onPressed: () => _pronounce(context),
        ),
      ],
    );
  }
}

class _MainEntry extends StatefulWidget {
  const _MainEntry({required this.gateway, required this.entry});

  final LookupGateway gateway;
  final EntryView entry;

  @override
  State<_MainEntry> createState() => _MainEntryState();
}

class _MainEntryState extends State<_MainEntry> {
  bool _allSenses = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final e = widget.entry;
    const shown = LookupGateway.detailedSenses;
    final senses = _allSenses ? e.senses : e.senses.take(shown).toList();
    final forms = e.forms.take(16).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (e.generalTranslations.isNotEmpty) ...[
          _Section(l.translationsTitle),
          _Translations(e.generalTranslations, key: const Key('translations')),
        ],
        const SizedBox(height: 8),
        for (final (i, s) in senses.indexed)
          _Sense(index: i + 1, sense: s, gateway: widget.gateway),
        if (!_allSenses && e.senses.length > shown)
          TextButton(
            key: const Key('more-senses'),
            onPressed: () => setState(() => _allSenses = true),
            child: Text(l.moreSenses(e.senses.length - shown)),
          ),
        if (e.examples.isNotEmpty) ...[
          _Section(l.examplesTitle),
          for (final ex in e.examples)
            _Example(example: ex, gateway: widget.gateway),
        ],
        if (forms.isNotEmpty) ...[
          _Section(l.formsTitle),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final f in forms)
                Tooltip(
                  message: f.kind,
                  child: Chip(
                    label: Text(f.text),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
        ],
        if (e.illustrations.isNotEmpty) ...[
          _Section(l.picturesTitle),
          for (final p in e.illustrations) ...[
            SizedBox(
              height: 180,
              child: p.mediaType.contains('svg')
                  ? SvgPicture.memory(p.bytes, key: const Key('picture'))
                  : Image.memory(p.bytes, key: const Key('picture')),
            ),
            Text(
              l.pictureCredit(p.credit, p.license),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 4),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
}

/// Translations grouped by language, indirect ones labelled "via English".
class _Translations extends StatelessWidget {
  const _Translations(this.translations, {super.key});

  final List<TranslationView> translations;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final byLanguage = <String, List<TranslationView>>{};
    for (final t in translations) {
      (byLanguage[t.language] ??= []).add(t);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final MapEntry(key: lang, value: list) in byLanguage.entries) ...[
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${l.languageName(lang)}: ',
                  style: theme.textTheme.labelLarge,
                ),
                TextSpan(
                  text: list
                      .where((t) => !t.isIndirect)
                      .map((t) => t.text)
                      .join(', '),
                ),
              ],
            ),
          ),
          for (final t in list.where((t) => t.isIndirect))
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: t.text),
                  if (t.via != null)
                    TextSpan(
                      text: '  ${l.viaEnglish(t.via!)}',
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _Definition extends StatelessWidget {
  const _Definition({required this.index, required this.sense});

  final int index;
  final SenseView sense;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 24, child: Text('$index.')),
        Expanded(child: SelectableText(sense.definition)),
        _SaveButton(senseId: sense.id),
      ],
    ),
  );
}

class _Sense extends StatelessWidget {
  const _Sense({
    required this.index,
    required this.sense,
    required this.gateway,
  });

  final int index;
  final SenseView sense;
  final LookupGateway gateway;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Definition(index: index, sense: sense),
      Padding(
        padding: const EdgeInsets.only(left: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (sense.translations.isNotEmpty)
              _Translations(sense.translations),
            for (final ex in sense.examples)
              _Example(example: ex, gateway: gateway),
          ],
        ),
      ),
    ],
  );
}

class _Example extends StatelessWidget {
  const _Example({required this.example, required this.gateway});

  final ExampleView example;
  final LookupGateway gateway;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  example.text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
                for (final t in example.translations)
                  Text(t.text, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          IconButton(
            key: Key('lookup-${example.text}'),
            tooltip: l.lookUpWords,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.touch_app_outlined, size: 20),
            onPressed: () => showLookupSheet(
              context,
              gateway: gateway,
              sentence: example.text,
              language: example.language,
            ),
          ),
        ],
      ),
    );
  }
}

/// Saves or unsaves one sense.
class _SaveButton extends ConsumerWidget {
  const _SaveButton({required this.senseId});

  final String senseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final item = ref
        .watch(savedItemsProvider)
        .value
        ?.where((i) => i.senseId == senseId)
        .firstOrNull;
    final saved = item != null;
    return IconButton(
      key: Key('save-$senseId'),
      tooltip: saved ? l.unsaveSense : l.saveSense,
      visualDensity: VisualDensity.compact,
      isSelected: saved,
      icon: const Icon(Icons.bookmark_border),
      selectedIcon: const Icon(Icons.bookmark),
      onPressed: () async {
        final u = await ref.read(userDataProvider.future);
        if (u == null) return;
        final r = saved ? await u.remove(item.id) : await u.save(senseId);
        ref.invalidate(savedItemsProvider);
        if (!context.mounted) return;
        showMessage(context, switch (r) {
          Ready() => saved ? l.removedSnack : l.savedSnack,
          _ => l.actionFailed,
        });
      },
    );
  }
}
