import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'placeholder_screen.dart';
import 'tab_shell.dart';

typedef _Title = String Function(AppLocalizations l10n);

final routerProvider = Provider<GoRouter>((ref) {
  final rootKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => TabShell(shell: shell),
        branches: [
          _tab('/home', (l10n) => l10n.tabHome),
          _tab('/areas', (l10n) => l10n.tabAreas),
          _tab('/coach', (l10n) => l10n.tabCoach),
          _tab('/profile', (l10n) => l10n.tabProfile),
        ],
      ),
      GoRoute(
        path: '/record',
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: _screen('/record', (l10n) => l10n.record),
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _tab(String path, _Title title) => StatefulShellBranch(
  routes: [
    GoRoute(path: path, builder: (context, state) => _screen(path, title)),
  ],
);

Widget _screen(String path, _Title title) => Builder(
  key: ValueKey(path),
  builder: (context) =>
      PlaceholderScreen(title: title(AppLocalizations.of(context))),
);
