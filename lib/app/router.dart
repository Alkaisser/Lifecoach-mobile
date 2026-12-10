import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/account_screen.dart';
import '../features/auth/code_screen.dart';
import '../features/auth/email_form.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/session.dart';
import '../features/auth/welcome_screen.dart';
import '../l10n/app_localizations.dart';
import 'placeholder_screen.dart';
import 'tab_shell.dart';

typedef _Title = String Function(AppLocalizations l10n);

const _signedOutRoutes = {'/welcome', '/login', '/code'};

final routerProvider = Provider<GoRouter>((ref) {
  final rootKey = GlobalKey<NavigatorState>();
  final sessionChanges = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => sessionChanges.value++);
  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/home',
    refreshListenable: sessionChanges,
    redirect: (context, state) {
      final signedOutRoute = _signedOutRoutes.contains(state.matchedLocation);
      if (ref.read(sessionProvider).value == null) {
        return signedOutRoute ? null : '/welcome';
      }
      return signedOutRoute ? '/home' : null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (context, state) =>
            const WelcomeScreen(key: ValueKey('/welcome')),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(key: ValueKey('/login')),
      ),
      GoRoute(
        path: '/code',
        redirect: (context, state) =>
            state.extra is CodeRequest ? null : '/login',
        builder: (context, state) => CodeScreen(
          key: const ValueKey('/code'),
          request: state.extra! as CodeRequest,
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => TabShell(shell: shell),
        branches: [
          _tab('/home', (l10n) => l10n.tabHome),
          _tab('/areas', (l10n) => l10n.tabAreas),
          _tab('/coach', (l10n) => l10n.tabCoach),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) =>
                    const AccountScreen(key: ValueKey('/profile')),
              ),
            ],
          ),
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
  ref.onDispose(() {
    router.dispose();
    sessionChanges.dispose();
  });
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
