import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/session.dart';
import '../l10n/app_localizations.dart';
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
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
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
