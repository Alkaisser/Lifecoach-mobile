import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import 'api_action.dart';
import 'session.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> with ApiAction {
  Future<void> _startGuest() => run(() async {
    final guest = await ref.read(apiClientProvider).startGuest();
    await ref
        .read(sessionProvider.notifier)
        .start(guest.token, guestExpiresAt: guest.expiresAt, isNew: true);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                l10n.appTitle,
                style: text.displaySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(l10n.welcomeTagline, textAlign: TextAlign.center),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: busy ? null : _startGuest,
                child: Text(l10n.tryWithoutAccount),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: busy ? null : () => context.push('/login'),
                child: Text(l10n.signInWithEmail),
              ),
              const SizedBox(height: 16),
              errorText(),
            ],
          ),
        ),
      ),
    );
  }
}
