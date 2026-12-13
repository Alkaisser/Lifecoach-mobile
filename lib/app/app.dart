import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/session.dart';
import '../features/profile/settings.dart';
import '../l10n/app_localizations.dart';
import 'outbox_sync.dart';
import 'router.dart';
import 'theme.dart';

class LifeCoachApp extends ConsumerWidget {
  const LifeCoachApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The router needs to know whether there is a session before its first page.
    if (ref.watch(sessionProvider.select((session) => session.isLoading))) {
      return const SizedBox.shrink();
    }
    final settings = ref.watch(settingsProvider).value;
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.values.byName(settings?.theme ?? 'system'),
      locale: settings == null ? null : Locale(settings.language),
      builder: (context, child) =>
          OutboxSync(child: _scaled(context, settings?.textScale ?? 1, child!)),
      // The generated AppLocalizations.localizationsDelegates points at the
      // Material localizations of the Flutter SDK, not the material_ui ones.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}

/// The text multiplier of the user on top of the one of the system.
Widget _scaled(BuildContext context, double factor, Widget child) {
  final media = MediaQuery.of(context);
  final system = media.textScaler.scale(14) / 14;
  return MediaQuery(
    data: factor == 1
        ? media
        : media.copyWith(textScaler: TextScaler.linear(system * factor)),
    child: child,
  );
}
