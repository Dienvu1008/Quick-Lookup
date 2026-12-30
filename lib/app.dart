import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/platform/desktop.dart';
import 'core/platform/intake.dart';
import 'core/settings/app_settings.dart';

import 'core/datasets/language_rules.dart';
import 'core/providers.dart';
import 'core/sdk/outcome.dart';
import 'features/credits/credits_screen.dart';
import 'features/datasets/languages_screen.dart';
import 'features/entry/entry_screen.dart';
import 'features/history/history_screen.dart';
import 'features/intake/intake_screen.dart';
import 'features/popup/popup_controller.dart';
import 'features/popup/popup_view.dart';
import 'features/popup/soak.dart';
import 'features/reading/reading_screen.dart';
import 'features/review/review_screen.dart';
import 'features/search/search_screen.dart';
import 'features/stats/stats_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/status/status_screen.dart';
import 'features/vocabulary/collection_screen.dart';
import 'features/vocabulary/saved_item_screen.dart';
import 'features/vocabulary/saved_screen.dart';
import 'l10n/generated/app_localizations.dart';

/// Routes: `/` search, `/entry/:lang/:headword`, `/saved` (`item/:id`,
/// `collection/:id`), `/history`, `/settings`, `/credits`, `/lookup?q=&origin=&lang=`,
/// `/status`, `/languages`.
GoRouter buildRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, state) =>
          SearchScreen(initialQuery: state.uri.queryParameters['q']),
      routes: [
        GoRoute(
          path: 'entry/:lang/:headword',
          builder: (_, state) => EntryScreen(
            language: state.pathParameters['lang']!,
            headword: state.pathParameters['headword']!,
          ),
        ),
        GoRoute(path: 'status', builder: (_, _) => const StatusScreen()),
        GoRoute(path: 'credits', builder: (_, _) => const CreditsScreen()),
        GoRoute(path: 'languages', builder: (_, _) => const LanguagesScreen()),
        GoRoute(path: 'history', builder: (_, _) => const HistoryScreen()),
        GoRoute(path: 'read', builder: (_, _) => const ReadingScreen()),
        GoRoute(path: 'stats', builder: (_, _) => const StatsScreen()),
        GoRoute(
          path: 'review',
          builder: (_, state) => ReviewScreen(
            collectionId: state.uri.queryParameters['collection'],
          ),
        ),
        GoRoute(path: 'settings', builder: (_, _) => const SettingsScreen()),
        GoRoute(
          path: 'lookup',
          builder: (_, state) => IntakeScreen(
            text: state.uri.queryParameters['q'] ?? '',
            origin: state.uri.queryParameters['origin'] ?? 'share',
            lang: state.uri.queryParameters['lang'],
          ),
        ),
        GoRoute(
          path: 'saved',
          builder: (_, _) => const SavedScreen(),
          routes: [
            GoRoute(
              path: 'item/:id',
              builder: (_, state) =>
                  SavedItemScreen(itemId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: 'collection/:id',
              builder: (_, state) =>
                  CollectionScreen(collectionId: state.pathParameters['id']!),
            ),
          ],
        ),
      ],
    ),
  ],
);

class QuickLookupApp extends StatefulWidget {
  const QuickLookupApp({super.key});

  @override
  State<QuickLookupApp> createState() => _QuickLookupAppState();
}

class _QuickLookupAppState extends State<QuickLookupApp> {
  late final GoRouter _router = buildRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
    darkTheme: ThemeData(
      colorSchemeSeed: Colors.indigo,
      brightness: Brightness.dark,
      useMaterial3: true,
    ),
    routerConfig: _router,
    builder: (context, child) => _Shell(router: _router, child: child!),
  );
}

/// Wraps every screen: reopens the dictionary when a language is installed
/// or removed, and on Windows connects the hotkey popup. While the popup is
/// on screen the app's screens stay alive behind it (offstage), so closing
/// the popup returns to where the user was.
class _Shell extends ConsumerStatefulWidget {
  const _Shell({required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<_Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<_Shell> {
  final _subscriptions = <StreamSubscription<void>>[];
  AppSettings? _configured;
  PopupSoak? _soak;
  Locale? _configuredLocale;

  DesktopIntegration get _desktop => ref.read(desktopProvider);

  @override
  void initState() {
    super.initState();
    final popup = ref.read(popupProvider.notifier);
    _subscriptions
      ..add(_desktop.lookups.listen((r) => popup.show(r)))
      ..add(_desktop.hidden.listen((_) => popup.clear()))
      ..add(
        _desktop.settingsRequests.listen(
          (_) => widget.router.push('/settings'),
        ),
      );
    final intake = ref.read(intakeProvider);
    _subscriptions.add(intake.requests.listen(_showIntake));
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final first = await intake.initial().catchError((Object _) => null);
      if (first != null && mounted) _showIntake(first);
    });
    if (_desktop.isSupported) {
      // Warm the dictionary for the first hotkey lookup, each time it opens.
      ref.listenManual(gatewayProvider, (_, next) {
        if (next.value case Ready(:final value)) {
          value.warmUp().ignore();
          _soak ??= PopupSoak.startIfRequested(popup, _desktop);
        }
      }, fireImmediately: true);
    }
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _soak?.stop();
    super.dispose();
  }

  /// Sends the hotkey, capture method and tray texts to the runner once
  /// the settings are read, and again when they or the language change.
  void _configure(AppSettings settings) {
    final locale = Localizations.localeOf(context);
    if (!_desktop.isSupported ||
        (identical(settings, _configured) && locale == _configuredLocale)) {
      return;
    }
    _configured = settings;
    _configuredLocale = locale;
    final l = AppLocalizations.of(context);
    _desktop.configure(settings, (
      open: l.trayOpen,
      clipboard: l.trayClipboard,
      settings: l.settingsTitle,
      quit: l.trayQuit,
      tooltip: l.appTitle,
    )).ignore();
  }

  /// Text from another app: its entry on the lookup screen. A lookup screen
  /// on top is replaced, so Back still returns to the other app.
  void _showIntake(IntakeRequest r) {
    final uri = Uri(
      path: '/lookup',
      queryParameters: {
        'q': r.text,
        'origin': r.origin,
        if (r.lang != null) 'lang': r.lang!,
      },
    ).toString();
    final top = widget.router.state.uri.path;
    if (top == '/lookup') {
      widget.router.pushReplacement(uri);
    } else {
      widget.router.push(uri);
    }
  }

  void _openInApp({String? language, String? headword, String? query}) {
    if (headword != null && language != null) {
      widget.router.push(entryPath(language, headword));
    } else {
      widget.router.go(
        query == null || query.trim().isEmpty
            ? '/'
            : Uri(path: '/', queryParameters: {'q': query.trim()}).toString(),
      );
    }
    ref.read(popupProvider.notifier).clear();
    _desktop.openApp().ignore();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(languageStatesProvider, (prev, next) {
      final before = prev?.value;
      final after = next.value;
      if (before != null &&
          after != null &&
          LanguageRules.installedSetChanged(before, after)) {
        ref.invalidate(appPathsProvider);
      }
    });
    final settings = ref.watch(settingsProvider).value;
    if (settings != null) _configure(settings);
    final popupShown = ref.watch(
      popupProvider.select((s) => s.phase != PopupPhase.idle),
    );
    return Stack(
      children: [
        Offstage(offstage: popupShown, child: widget.child),
        if (popupShown)
          Positioned.fill(
            // Its own overlay: the shell is above the navigator's overlay,
            // and tooltips need one.
            child: Overlay(
              initialEntries: [
                OverlayEntry(
                  builder: (_) => PopupView(onOpenInApp: _openInApp),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
