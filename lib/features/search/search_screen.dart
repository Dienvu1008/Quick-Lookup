import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/sdk/lookup_gateway.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/views.dart';
import '../../l10n/generated/app_localizations.dart';
import '../common/dictionary_gate.dart';
import '../entry/entry_screen.dart';
import '../review/review_providers.dart';

/// Home screen: search box, language scope, suggestions and results.
class SearchScreen extends ConsumerWidget {
  const SearchScreen({super.key, this.initialQuery});

  /// Searched at once, for example from the popup's search button.
  final String? initialQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final canManage =
        ref.watch(packDeliveryProvider).value?.canManageLanguages ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.appTitle),
        actions: [
          IconButton(
            key: const Key('open-review'),
            tooltip: l.reviewDueTooltip,
            icon: Badge(
              isLabelVisible: (ref.watch(dueCountProvider).value ?? 0) > 0,
              label: Text('${ref.watch(dueCountProvider).value ?? 0}'),
              child: const Icon(Icons.school_outlined),
            ),
            onPressed: () async {
              await context.push('/review');
              ref.invalidate(dueCountProvider);
            },
          ),
          IconButton(
            key: const Key('open-reading'),
            tooltip: l.readingTooltip,
            icon: const Icon(Icons.chrome_reader_mode_outlined),
            onPressed: () => context.push('/read'),
          ),
          IconButton(
            key: const Key('open-saved'),
            tooltip: l.savedTitle,
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: () => context.push('/saved'),
          ),
          IconButton(
            key: const Key('open-history'),
            tooltip: l.historyTitle,
            icon: const Icon(Icons.history),
            onPressed: () => context.push('/history'),
          ),
          if (ref.watch(desktopProvider).isSupported)
            IconButton(
              key: const Key('open-settings'),
              tooltip: l.settingsTitle,
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.push('/settings'),
            ),
          if (canManage)
            IconButton(
              key: const Key('open-languages'),
              tooltip: l.languagesButton,
              icon: const Icon(Icons.translate),
              onPressed: () => context.push('/languages'),
            ),
          IconButton(
            key: const Key('open-status'),
            tooltip: l.statusButton,
            icon: const Icon(Icons.info_outline),
            onPressed: () => context.push('/status'),
          ),
        ],
      ),
      body: DictionaryGate(
        builder: (context, gateway) => _SearchBody(
          key: ValueKey((gateway, initialQuery)),
          gateway: gateway,
          initialQuery: initialQuery,
        ),
      ),
    );
  }
}

class _SearchBody extends StatefulWidget {
  const _SearchBody({super.key, required this.gateway, this.initialQuery});

  final LookupGateway gateway;
  final String? initialQuery;

  @override
  State<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends State<_SearchBody> {
  static const _debounce = Duration(milliseconds: 250);

  final _controller = TextEditingController();
  Timer? _timer;
  String? _scope;
  int _request = 0;
  String _query = '';
  List<SearchHit>? _hits;
  List<String> _suggestions = const [];

  @override
  void initState() {
    super.initState();
    final q = widget.initialQuery;
    if (q != null && q.isNotEmpty) {
      _controller.text = q;
      _run(q);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _changed(String text) {
    _timer?.cancel();
    _timer = Timer(_debounce, () => _run(text));
  }

  Future<void> _run(String text) async {
    _timer?.cancel();
    final id = ++_request;
    final q = text.trim();
    if (q.isEmpty) {
      setState(() {
        _query = '';
        _hits = null;
        _suggestions = const [];
      });
      return;
    }
    final g = widget.gateway;
    final results = await Future.wait([
      g.search(q, sourceLanguage: _scope),
      g.autocomplete(q, sourceLanguage: _scope),
    ]);
    if (!mounted || id != _request) return;
    setState(() {
      _query = q;
      _hits = switch (results[0]) {
        Ready(:final value) => value as List<SearchHit>,
        _ => const [],
      };
      _suggestions = switch (results[1]) {
        Ready(:final value) => [
          for (final s in value as List<String>)
            if (s != q) s,
        ],
        _ => const [],
      };
    });
  }

  void _useSuggestion(String s) {
    _controller.text = s;
    _controller.selection = TextSelection.collapsed(offset: s.length);
    _run(s);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final languages = widget.gateway.status.languages;
    final hits = _hits;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            key: const Key('search-field'),
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l.searchHint,
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: _controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l.clearSearch,
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _controller.clear();
                        _run('');
                      },
                    ),
            ),
            onChanged: (t) {
              setState(() {}); // Clear button.
              _changed(t);
            },
            onSubmitted: _run,
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final code in [null, ...languages])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    key: Key('scope-${code ?? 'all'}'),
                    label: Text(
                      code == null ? l.allLanguages : l.languageName(code),
                    ),
                    selected: _scope == code,
                    onSelected: (_) {
                      setState(() => _scope = code);
                      _run(_controller.text);
                    },
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: PackProblems(gateway: widget.gateway),
        ),
        if (_suggestions.isNotEmpty)
          SizedBox(
            height: 48,
            child: ListView(
              key: const Key('suggestions'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final s in _suggestions)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(s),
                      onPressed: () => _useSuggestion(s),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: hits == null
              ? const SizedBox.shrink()
              : hits.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l.noResults, key: const Key('no-results')),
                )
              : ListView.builder(
                  itemCount: hits.length,
                  itemBuilder: (context, i) => _HitTile(
                    gateway: widget.gateway,
                    hit: hits[i],
                    query: _query,
                    showLanguage: _scope == null,
                  ),
                ),
        ),
      ],
    );
  }
}

class _HitTile extends StatelessWidget {
  const _HitTile({
    required this.gateway,
    required this.hit,
    required this.query,
    required this.showLanguage,
  });

  final LookupGateway gateway;
  final SearchHit hit;
  final String query;
  final bool showLanguage;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListTile(
      key: Key('hit-${hit.language}-${hit.headword}'),
      title: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: hit.headword),
            if (hit.matchedField == 'form')
              TextSpan(
                text: '  ${l.baseFormOf(query)}',
                style: theme.textTheme.bodySmall,
              ),
          ],
        ),
      ),
      subtitle: hit.gloss.isEmpty
          ? null
          : Text(hit.gloss, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: showLanguage
          ? Text(hit.language, style: theme.textTheme.labelMedium)
          : null,
      onTap: () {
        // History is written in the background; the SDK skips it when off.
        unawaited(
          gateway.userData.recordLookup(
            lexemeId: hit.lexemeId,
            query: query,
            language: hit.language,
          ),
        );
        context.push(entryPath(hit.language, hit.headword));
      },
    );
  }
}
