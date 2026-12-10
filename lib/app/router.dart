import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/account_screen.dart';
import '../features/auth/code_screen.dart';
import '../features/auth/email_form.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/save_progress/save_progress_screen.dart';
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
  // Only what the redirect reads: a refresh while a modal is popped restores it.
  ref.listen(
    sessionProvider.select(
      (session) => (session.value == null, session.value?.guestExpired),
    ),
    (_, _) => sessionChanges.value++,
  );
  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/home',
    refreshListenable: sessionChanges,
    redirect: (context, state) {
      final signedOutRoute = _signedOutRoutes.contains(state.matchedLocation);
      final session = ref.read(sessionProvider).value;
      if (session == null) return signedOutRoute ? null : '/welcome';
      if (session.guestExpired) {
        return state.matchedLocation == '/save-progress'
            ? null
            : '/save-progress';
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
      _modal(rootKey, '/record', _screen('/record', (l10n) => l10n.record)),
      _modal(
        rootKey,
        '/save-progress',
        const SaveProgressScreen(key: ValueKey('/save-progress')),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    sessionChanges.dispose();
  });
  return router;
});

GoRoute _modal(GlobalKey<NavigatorState> rootKey, String path, Widget child) =>
    GoRoute(
      path: path,
      parentNavigatorKey: rootKey,
      pageBuilder: (context, state) => MaterialPage(
        key: state.pageKey,
        fullscreenDialog: true,
        child: child,
      ),
    );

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
