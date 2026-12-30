import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/languages/language_registry.dart';
import '../../core/providers.dart';
import '../../core/sdk/lookup_gateway.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/views.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import 'popup_controller.dart';

/// The compact entry shown at the cursor after the hotkey. Esc closes it,
/// Enter opens the full entry in the app window.
class PopupView extends ConsumerStatefulWidget {
  const PopupView({super.key, required this.onOpenInApp});

  /// Opens [headword] in [language] in the app window, or the search screen
  /// with [query] when there is no entry.
  final void Function({String? language, String? headword, String? query})
  onOpenInApp;

  @override
  ConsumerState<PopupView> createState() => _PopupViewState();
}

class _PopupViewState extends ConsumerState<PopupView> {
  final _focus = FocusNode(debugLabel: 'popup');
  int _paintedSeq = -1;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _open(PopupState s) {
    final c = s.candidate;
    if (c != null) {
      widget.onOpenInApp(language: s.lookup!.language, headword: c.lemma);
    } else {
      widget.onOpenInApp(query: s.request?.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(popupProvider);
    final desktop = ref.read(desktopProvider);
    final seq = s.request?.seq ?? -1;
    final contentReady =
        s.phase != PopupPhase.loading && s.phase != PopupPhase.idle;
    if (contentReady && seq != _paintedSeq) {
      _paintedSeq = seq;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        desktop
            .painted(
              seq,
              detail:
                  '${ref.read(popupProvider.notifier).timing}, '
                  'painted ${ref.read(popupProvider.notifier).shown.elapsedMilliseconds} ms after the request',
            )
            .ignore();
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_focus.hasFocus) _focus.requestFocus();
    });
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: (_, e) {
        if (e is! KeyDownEvent) return KeyEventResult.ignored;
        if (e.logicalKey == LogicalKeyboardKey.escape) {
          desktop.dismiss().ignore();
          return KeyEventResult.handled;
        }
        if (e.logicalKey == LogicalKeyboardKey.enter) {
          _open(s);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Material(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 6, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _Body(state: s)),
              _Footer(state: s, onOpen: () => _open(s), l: l),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.state});

  final PopupState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hotkey = ref.watch(settingsProvider).value?.hotkey ?? Hotkey.standard;
    switch (state.phase) {
      case PopupPhase.idle:
        return const SizedBox.shrink();
      case PopupPhase.loading:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              state.request?.text ?? '',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
        );
      case PopupPhase.nothingSelected:
        return Text(
          l.popupNothingSelected(hotkey.label),
          key: const Key('popup-nothing'),
        );
      case PopupPhase.unavailable:
        return Text(l.preparingDictionary, key: const Key('popup-preparing'));
      case PopupPhase.noEntry:
        return Text(
          l.noEntryForWord(state.request?.text ?? ''),
          key: const Key('popup-no-entry'),
        );
      case PopupPhase.ready:
        return _Entry(state: state);
    }
  }
}

class _Entry extends ConsumerWidget {
  const _Entry({required this.state});

  final PopupState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = state.candidate!;
    final lookup = state.lookup!;
    final e = state.entry;
    final ipa = e?.pronunciations.take(2).map((p) => p.ipa).join('  ') ?? '';
    final vi = [
      for (final t in e?.generalTranslations ?? const <TranslationView>[])
        if (t.language == Languages.translationTarget) t.text,
    ];
    final other = [
      for (final t in e?.generalTranslations ?? const <TranslationView>[])
        if (t.language != Languages.translationTarget) t,
    ];
    final senses = e?.senses.take(3).toList();
    return ListView(
      padding: const EdgeInsets.only(right: 8),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                c.lemma,
                key: const Key('popup-headword'),
                style: theme.textTheme.headlineSmall,
              ),
            ),
            IconButton(
              key: const Key('popup-pronounce'),
              tooltip: l.pronounce,
              icon: const Icon(Icons.volume_up),
              onPressed: () async {
                final g = await ref.read(gatewayProvider.future);
                if (g case Ready<LookupGateway>(:final value)) {
                  await value.pronounce(c.lemma, lookup.language);
                }
              },
            ),
          ],
        ),
        Text(
          [
            l.languageName(lookup.language),
            c.partOfSpeech,
            if (c.matchKind != 'exactLemma') l.matchKind(c.matchKind),
            if (ipa.isNotEmpty) ipa,
          ].join(' · '),
          style: theme.textTheme.labelMedium,
        ),
        if (lookup.candidates.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final (i, other) in lookup.candidates.take(5).indexed)
                  ChoiceChip(
                    key: Key('popup-candidate-$i'),
                    visualDensity: VisualDensity.compact,
                    label: Text('${other.lemma} · ${other.partOfSpeech}'),
                    selected: i == state.selected,
                    onSelected: (_) =>
                        ref.read(popupProvider.notifier).select(i),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        if (vi.isNotEmpty)
          Text(
            vi.join(', '),
            key: const Key('popup-translations'),
            style: theme.textTheme.titleMedium,
          ),
        for (final t in other.take(3))
          Text('${t.language}: ${t.text}', style: theme.textTheme.bodySmall),
        const SizedBox(height: 4),
        if (senses == null)
          Text(c.firstDefinition)
        else
          for (final (i, s) in senses.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('${i + 1}. ${s.definition}'),
            ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.state, required this.onOpen, required this.l});

  final PopupState state;
  final VoidCallback onOpen;
  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    final r = state.request;
    final note = r == null
        ? null
        : r.elevatedTarget
        ? l.popupElevated
        : r.copySkipped
        ? l.popupCopySkipped
        : r.source == 'clipboard'
        ? l.popupFromClipboard
        : null;
    return Row(
      children: [
        Expanded(
          child: note == null
              ? const SizedBox.shrink()
              : Text(
                  note,
                  key: const Key('popup-note'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
        ),
        TextButton(
          key: const Key('popup-open'),
          onPressed: onOpen,
          child: Text(
            state.phase == PopupPhase.ready ? l.openInApp : l.searchInApp,
          ),
        ),
      ],
    );
  }
}
