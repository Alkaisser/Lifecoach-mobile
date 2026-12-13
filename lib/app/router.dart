import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/areas/area_screen.dart';
import '../features/areas/areas_screen.dart';
import '../features/auth/code_screen.dart';
import '../features/auth/email_form.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/save_progress/save_progress_screen.dart';
import '../features/auth/session.dart';
import '../features/auth/welcome_screen.dart';
import '../features/coach/coach_screen.dart';
import '../features/coach/voice_mode/voice_mode_screen.dart';
import '../features/coach/why/why_screen.dart';
import '../features/goals/goals_screen.dart';
import '../features/goals/new_goal_screen.dart';
import '../features/home/home_screen.dart';
import '../features/metrics/metrics_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/onboarding/choose_areas_screen.dart';
import '../features/onboarding/custom_area_screen.dart';
import '../features/onboarding/depth_screen.dart';
import '../features/onboarding/discover/discover_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/privacy/privacy_screen.dart';
import '../features/weights/weights_screen.dart';
import '../features/record/correct_record_screen.dart';
import '../features/record/record_screen.dart';
import 'tab_shell.dart';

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
      if (!signedOutRoute) return null;
      return session.isNew ? '/onboarding/areas' : '/home';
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
      GoRoute(
        path: '/onboarding/areas',
        builder: (context, state) =>
            const ChooseAreasScreen(key: ValueKey('/onboarding/areas')),
      ),
      GoRoute(
        path: '/onboarding/discover',
        builder: (context, state) =>
            const DiscoverScreen(key: ValueKey('/onboarding/discover')),
      ),
      GoRoute(
        path: '/onboarding/custom-area',
        builder: (context, state) =>
            const CustomAreaScreen(key: ValueKey('/onboarding/custom-area')),
      ),
      GoRoute(
        path: '/onboarding/depth',
        builder: (context, state) =>
            const DepthScreen(key: ValueKey('/onboarding/depth')),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => TabShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) =>
                    const HomeScreen(key: ValueKey('/home')),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/areas',
                builder: (context, state) =>
                    const AreasScreen(key: ValueKey('/areas')),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/coach',
                builder: (context, state) =>
                    const CoachScreen(key: ValueKey('/coach')),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) =>
                    const ProfileScreen(key: ValueKey('/profile')),
              ),
            ],
          ),
        ],
      ),
      _modal(rootKey, '/record', const RecordScreen(key: ValueKey('/record'))),
      GoRoute(
        path: '/area/:id',
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: AreaScreen(
            key: const ValueKey('/area'),
            areaId: state.pathParameters['id']!,
          ),
        ),
      ),
      GoRoute(
        path: '/records/:id',
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: CorrectRecordScreen(
            key: const ValueKey('/records'),
            recordId: state.pathParameters['id']!,
          ),
        ),
      ),
      GoRoute(
        path: '/metrics/:areaId',
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: MetricsScreen(
            key: const ValueKey('/metrics'),
            areaId: state.pathParameters['areaId']!,
          ),
        ),
      ),
      _modal(
        rootKey,
        '/coach/voice',
        const VoiceModeScreen(key: ValueKey('/coach/voice')),
      ),
      GoRoute(
        path: '/why/:insightId',
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: WhyScreen(
            key: const ValueKey('/why'),
            insightId: state.pathParameters['insightId']!,
          ),
        ),
      ),
      _modal(
        rootKey,
        '/notifications',
        const NotificationsScreen(key: ValueKey('/notifications')),
      ),
      _modal(rootKey, '/goals', const GoalsScreen(key: ValueKey('/goals'))),
      _modal(
        rootKey,
        '/privacy',
        const PrivacyScreen(key: ValueKey('/privacy')),
      ),
      _modal(
        rootKey,
        '/weights',
        const WeightsScreen(key: ValueKey('/weights')),
      ),
      _modal(
        rootKey,
        '/goals/new',
        const NewGoalScreen(key: ValueKey('/goals/new')),
      ),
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
