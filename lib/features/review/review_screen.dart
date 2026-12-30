import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/sdk/lookup_gateway.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/reviews.dart';
import '../../core/sdk/views.dart';
import '../../l10n/generated/app_localizations.dart';
import '../common/dialogs.dart';
import '../common/dictionary_gate.dart';
import '../vocabulary/user_data_providers.dart';
import 'review_providers.dart';
import 'review_session.dart';

/// Review of the cards that are due: question, answer, four ratings. With
/// [collectionId], only the words of that collection.
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key, this.collectionId});

  final String? collectionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final collections = ref.watch(collectionsProvider);
    final collection = collectionId == null
        ? null
        : collections.value?.where((c) => c.id == collectionId).firstOrNull;
    if (collectionId != null && collection == null) {
      // Still loading, or the collection was deleted meanwhile.
      return Scaffold(
        appBar: AppBar(title: Text(l.reviewTitle)),
        body: collections.isLoading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l.reviewCollectionGone),
              ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          collection == null ? l.reviewTitle : l.reviewOf(collection.name),
        ),
        actions: [
          IconButton(
            key: const Key('open-stats'),
            tooltip: l.statsOpen,
            icon: const Icon(Icons.insights_outlined),
            onPressed: () => context.push('/stats'),
          ),
        ],
      ),
      body: DictionaryGate(
        builder: (context, gateway) => _ReviewBody(
          key: ValueKey(gateway),
          gateway: gateway,
          only: collection?.itemIds,
          collectionId: collectionId,
        ),
      ),
    );
  }
}

class _ReviewBody extends ConsumerStatefulWidget {
  const _ReviewBody({
    super.key,
    required this.gateway,
    this.only,
    this.collectionId,
  });

  final LookupGateway gateway;

  /// Saved item ids of the collection being reviewed; null for all.
  final Set<String>? only;
  final String? collectionId;

  @override
  ConsumerState<_ReviewBody> createState() => _ReviewBodyState();
}

class _ReviewBodyState extends ConsumerState<_ReviewBody> {
  late final ReviewSessionController _session;
  final _focus = FocusNode(debugLabel: 'review');
  Timer? _timer;

  Reviews get _reviews => widget.gateway.reviews;

  @override
  void initState() {
    super.initState();
    _session = ReviewSessionController(
      loadDue: (now, limit) async =>
          switch (await _reviews.due(now, limit: limit, only: widget.only)) {
            Ready(:final value) => value,
            _ => const [],
          },
      rate: (card, grade, now) async => switch (await _reviews.rate(
        card.id,
        grade,
        now,
        collectionId: widget.collectionId,
      )) {
        Ready(:final value) => value,
        _ => null,
      },
    )..start();
    // A clicked button takes the focus and is then removed with its card;
    // take the focus back so that Space and 1 to 4 keep working.
    _session.addListener(() {
      if (mounted && !_focus.hasPrimaryFocus) _focus.requestFocus();
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_session.phase == ReviewPhase.waiting) setState(_session.tick);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _session.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _addAll() async {
    final l = AppLocalizations.of(context);
    final r = await _reviews.enableAll(only: widget.only);
    if (!mounted) return;
    switch (r) {
      case Ready(:final value):
        ref.invalidate(cardCountProvider);
        showMessage(context, l.reviewAdded(value));
        if (value > 0) await _session.start();
      case _:
        showMessage(context, l.actionFailed);
    }
  }

  /// Keyboard: Space or Enter shows the answer, 1 to 4 rate it.
  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (_session.phase == ReviewPhase.question &&
        (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.enter)) {
      _session.reveal();
      return KeyEventResult.handled;
    }
    if (_session.phase == ReviewPhase.answer) {
      final grade = switch (key) {
        LogicalKeyboardKey.digit1 ||
        LogicalKeyboardKey.numpad1 => ReviewGrade.again,
        LogicalKeyboardKey.digit2 ||
        LogicalKeyboardKey.numpad2 => ReviewGrade.hard,
        LogicalKeyboardKey.digit3 ||
        LogicalKeyboardKey.numpad3 => ReviewGrade.good,
        LogicalKeyboardKey.digit4 ||
        LogicalKeyboardKey.numpad4 => ReviewGrade.easy,
        _ => null,
      };
      if (grade != null) {
        _session.answer(grade);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _focus,
    autofocus: true,
    onKeyEvent: _onKey,
    child: ListenableBuilder(
      listenable: _session,
      builder: (context, _) => switch (_session.phase) {
        ReviewPhase.loading => const Center(child: CircularProgressIndicator()),
        ReviewPhase.question || ReviewPhase.answer => _CardView(
          session: _session,
          gateway: widget.gateway,
        ),
        ReviewPhase.waiting => _Waiting(session: _session),
        ReviewPhase.done => _Done(
          session: _session,
          onAddAll: _addAll,
          only: widget.only,
          collectionId: widget.collectionId,
        ),
      },
    ),
  );
}

class _CardView extends StatelessWidget {
  const _CardView({required this.session, required this.gateway});

  final ReviewSessionController session;
  final LookupGateway gateway;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final card = session.current!;
    final answered = session.phase == ReviewPhase.answer;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              l.reviewProgress(session.reviewed, session.remaining),
              key: const Key('review-progress'),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: SelectableText(
                    card.front,
                    key: const Key('review-front'),
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
                if (card.language != null)
                  IconButton(
                    key: const Key('review-pronounce'),
                    tooltip: l.pronounce,
                    icon: const Icon(Icons.volume_up_outlined),
                    onPressed: () =>
                        gateway.pronounce(card.front, card.language!),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (!answered)
              FilledButton(
                key: const Key('review-reveal'),
                onPressed: session.reveal,
                child: Text(l.reviewShowAnswer),
              )
            else ...[
              const Divider(),
              const SizedBox(height: 8),
              SelectableText(
                card.back,
                key: const Key('review-back'),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 24),
              if (session.saveFailed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    l.reviewSaveFailed,
                    key: const Key('review-save-failed'),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (grade, label) in [
                    (ReviewGrade.again, l.reviewAgain),
                    (ReviewGrade.hard, l.reviewHard),
                    (ReviewGrade.good, l.reviewGood),
                    (ReviewGrade.easy, l.reviewEasy),
                  ])
                    FilledButton.tonal(
                      key: Key('review-${grade.name}'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(120, 48),
                      ),
                      onPressed: () => session.answer(grade),
                      child: Text(label),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                l.reviewKeysAnswer,
                key: const Key('review-keys'),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.session});

  final ReviewSessionController session;

  static String _clock(Duration d) {
    final s = d.isNegative ? 0 : d.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final left = session.nextDueAt!.difference(DateTime.now());
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l.reviewProgress(session.reviewed, session.remaining),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Text(
              l.reviewWaiting(_clock(left)),
              key: const Key('review-waiting'),
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              key: const Key('review-finish'),
              onPressed: session.finish,
              child: Text(l.reviewFinish),
            ),
          ],
        ),
      ),
    );
  }
}

class _Done extends ConsumerWidget {
  const _Done({
    required this.session,
    required this.onAddAll,
    this.only,
    this.collectionId,
  });

  final ReviewSessionController session;
  final Future<void> Function() onAddAll;
  final Set<String>? only;
  final String? collectionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final saved = <SavedItemView>[
      for (final i in ref.watch(savedItemsProvider).value ?? <SavedItemView>[])
        if (only == null || only!.contains(i.id)) i,
    ];
    final empty = session.reviewed == 0;
    final cards = ref.watch(cardCountProvider(collectionId)).value;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                empty ? Icons.inbox_outlined : Icons.check_circle_outline,
                size: 48,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                empty ? l.reviewNoneDue : l.reviewDoneTitle,
                key: const Key('review-done-title'),
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              if (!empty) ...[
                const SizedBox(height: 8),
                Text(
                  l.reviewDoneSummary(session.reviewed),
                  key: const Key('review-summary'),
                  textAlign: TextAlign.center,
                ),
                if (session.again > 0)
                  Text(
                    l.reviewAgainCount(session.again),
                    textAlign: TextAlign.center,
                  ),
              ],
              // Offer to add words only while none of them has a card; with
              // cards that are simply not due, adding would do nothing.
              if (empty && saved.isNotEmpty && cards == 0) ...[
                const SizedBox(height: 8),
                Text(l.reviewNoCards, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('review-add-all'),
                  onPressed: onAddAll,
                  child: Text(l.reviewAddAll),
                ),
              ],
              const SizedBox(height: 16),
              TextButton(
                key: const Key('review-back-to-search'),
                onPressed: () =>
                    context.canPop() ? context.pop() : context.go('/'),
                child: Text(l.reviewBackToSearch),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
