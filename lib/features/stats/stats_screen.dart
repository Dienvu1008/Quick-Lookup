import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/sdk/lookup_gateway.dart';
import '../../core/sdk/outcome.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import '../common/dialogs.dart';
import '../vocabulary/user_data_providers.dart';
import 'review_stats.dart';

/// Statistics from the review journal, with the goal set in settings.
final reviewStatsProvider = FutureProvider.autoDispose<ReviewStats?>((
  ref,
) async {
  final g = await ref.watch(gatewayProvider.future);
  if (g is! Ready<LookupGateway>) return null;
  final gateway = g.value;
  final settings = await ref.watch(settingsProvider.future);
  final events = await gateway.journal.events();
  return ReviewStats.compute(
    events,
    now: DateTime.now(),
    goal: settings.dailyGoal,
  );
});

/// Progress of every collection: words, cards, due cards, recent ratings.
final collectionProgressProvider =
    FutureProvider.autoDispose<List<CollectionProgress>>((ref) async {
      final g = await ref.watch(gatewayProvider.future);
      if (g is! Ready<LookupGateway>) return const [];
      final gateway = g.value;
      final collections = await ref.watch(collectionsProvider.future);
      final events = await gateway.journal.events();
      final now = DateTime.now();
      return [
        for (final c in collections)
          CollectionProgress(
            collectionId: c.id,
            name: c.name,
            words: c.itemIds.length,
            cards: await gateway.reviews.cardCount(only: c.itemIds),
            due: switch (await gateway.reviews.due(now, only: c.itemIds)) {
              Ready(:final value) => value.length,
              _ => 0,
            },
            reviewedLast7Days: reviewedInLast7Days(events, c.itemIds, now),
          ),
      ];
    });

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  Future<void> _editGoal(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final l = AppLocalizations.of(context);
    final text = await askText(
      context,
      title: l.statsGoalTitle,
      action: l.statsGoalSave,
      initial: '${settings.dailyGoal}',
    );
    if (text == null || !context.mounted) return;
    final goal = int.tryParse(text.trim());
    if (goal == null || goal < 1 || goal > AppSettings.maxDailyGoal) {
      showMessage(context, l.statsGoalInvalid(AppSettings.maxDailyGoal));
      return;
    }
    await ref
        .read(settingsProvider.notifier)
        .save(settings.copyWith(dailyGoal: goal));
    ref.invalidate(reviewStatsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final stats = ref.watch(reviewStatsProvider);
    final settings = ref.watch(settingsProvider).value;
    final progress = ref.watch(collectionProgressProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: Text(l.statsTitle),
        actions: [
          if (settings != null)
            IconButton(
              key: const Key('stats-edit-goal'),
              tooltip: l.statsGoalTitle,
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => _editGoal(context, ref, settings),
            ),
        ],
      ),
      body: stats.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l.actionFailed)),
        data: (s) {
          if (s == null) return const SizedBox.shrink();
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (s.total == 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(l.statsEmpty, key: const Key('stats-empty')),
                    ),
                  Text(l.statsToday, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    l.statsTodayCount(s.today, s.goal),
                    key: const Key('stats-today'),
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: s.goal == 0 ? 0 : (s.today / s.goal).clamp(0, 1),
                    semanticsLabel: l.statsTodayCount(s.today, s.goal),
                  ),
                  if (s.goalMetToday)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l.statsGoalMet,
                        key: const Key('stats-goal-met'),
                        style: TextStyle(color: theme.colorScheme.primary),
                      ),
                    ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 32,
                    runSpacing: 16,
                    children: [
                      _Figure(
                        key: const Key('stats-streak'),
                        label: l.statsCurrentStreak,
                        value: l.statsDays(s.currentStreak),
                      ),
                      _Figure(
                        key: const Key('stats-longest'),
                        label: l.statsLongestStreak,
                        value: l.statsDays(s.longestStreak),
                      ),
                      _Figure(
                        key: const Key('stats-total'),
                        label: l.statsTotal,
                        value: '${s.total}',
                      ),
                      _Figure(
                        label: l.statsGoalDays,
                        value: l.statsDays(s.daysGoalMet),
                      ),
                      if (s.total > 0)
                        _Figure(
                          label: l.statsAgainShare,
                          value: '${(100 * s.again / s.total).round()} %',
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(l.statsLast30Days, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  _DayBars(days: s.recent, goal: s.goal),
                  if (s.since != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l.statsSince(
                          MaterialLocalizations.of(
                            context,
                          ).formatMediumDate(s.since!),
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  if (progress.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      l.statsCollections,
                      style: theme.textTheme.titleMedium,
                    ),
                    for (final p in progress)
                      ListTile(
                        key: Key('stats-collection-${p.name}'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(p.name),
                        subtitle: Text(
                          l.statsCollectionLine(
                            p.words,
                            p.cards,
                            p.due,
                            p.reviewedLast7Days,
                          ),
                        ),
                        trailing: p.due > 0
                            ? const Icon(Icons.school_outlined)
                            : null,
                        onTap: p.due > 0
                            ? () => context.push(
                                '/review?collection=${Uri.encodeQueryComponent(p.collectionId)}',
                              )
                            : null,
                      ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: theme.textTheme.titleLarge),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// One bar per day; the goal is a line across. Each bar has a label for
/// screen readers.
class _DayBars extends StatelessWidget {
  const _DayBars({required this.days, required this.goal});

  final List<DayActivity> days;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final local = MaterialLocalizations.of(context);
    final top = [
      goal,
      ...days.map((d) => d.reviews),
    ].reduce((a, b) => a > b ? a : b);
    const height = 96.0;
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          if (top > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: height * goal / top,
              child: Divider(height: 1, color: theme.colorScheme.outline),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final d in days)
                Expanded(
                  child: Semantics(
                    label: l.statsDayBar(
                      local.formatMediumDate(d.day),
                      d.reviews,
                    ),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      height: top == 0 ? 0 : height * d.reviews / top,
                      color: d.reviews >= goal
                          ? theme.colorScheme.primary
                          : theme.colorScheme.primary.withValues(alpha: 0.45),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
