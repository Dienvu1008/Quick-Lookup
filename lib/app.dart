import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/datasets/language_rules.dart';
import 'core/providers.dart';
import 'features/datasets/languages_screen.dart';
import 'features/entry/entry_screen.dart';
import 'features/search/search_screen.dart';
import 'features/status/status_screen.dart';
import 'l10n/generated/app_localizations.dart';

/// Routes: `/` search, `/entry/:lang/:headword`, `/status`, `/languages`.
GoRouter buildRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => const SearchScreen(),
      routes: [
        GoRoute(
          path: 'entry/:lang/:headword',
          builder: (_, state) => EntryScreen(
            language: state.pathParameters['lang']!,
            headword: state.pathParameters['headword']!,
          ),
        ),
        GoRoute(path: 'status', builder: (_, _) => const StatusScreen()),
        GoRoute(path: 'languages', builder: (_, _) => const LanguagesScreen()),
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
    builder: (context, child) => _PackWatcher(child: child!),
  );
}

/// Reopens the dictionary when a language is installed or removed, on
/// whichever screen the user is.
class _PackWatcher extends ConsumerWidget {
  const _PackWatcher({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(languageStatesProvider, (prev, next) {
      final before = prev?.value;
      final after = next.value;
      if (before != null &&
          after != null &&
          LanguageRules.installedSetChanged(before, after)) {
        ref.invalidate(appPathsProvider);
      }
    });
    return child;
  }
}
