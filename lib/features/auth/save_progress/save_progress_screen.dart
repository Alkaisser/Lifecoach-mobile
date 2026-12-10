import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api.dart';
import '../../../l10n/app_localizations.dart';
import '../api_action.dart';
import '../code_form.dart';
import '../email_form.dart';
import '../session.dart';

/// Turns the guest into an account with an email. It cannot be closed once the
/// guest period is over.
class SaveProgressScreen extends ConsumerStatefulWidget {
  const SaveProgressScreen({super.key});

  @override
  ConsumerState<SaveProgressScreen> createState() => _SaveProgressScreenState();
}

class _SaveProgressScreenState extends ConsumerState<SaveProgressScreen>
    with ApiAction {
  CodeRequest? _request;

  /// The challenge and code of an email that already has an account. The API
  /// keeps them valid so that they can be used to sign into it.
  (String, String)? _taken;

  Future<void> _save(
    CodeRequest request,
    String challengeId,
    String code,
  ) async {
    final api = ref.read(apiClientProvider);
    final session = ref.read(sessionProvider.notifier);
    setState(() => _taken = null);
    try {
      await api.saveGuestProgress(
        email: request.email,
        challengeId: challengeId,
        code: code,
        consents: request.consents,
      );
    } on ApiException catch (error) {
      if (error.code == 'invalid_token') return session.end();
      if (error.code == 'email_in_use' && mounted) {
        setState(() => _taken = (challengeId, code));
      }
      // Already saved, for example by a retry whose answer was lost.
      if (error.code != 'not_guest') rethrow;
    }
    await session.keepAccount();
    if (!mounted) return;
    context.canPop() ? context.pop() : context.go('/home');
  }

  Future<void> _signInExisting(CodeRequest request, (String, String) taken) =>
      run(() async {
        final (challengeId, code) = taken;
        final session = await ref
            .read(apiClientProvider)
            .verifyEmailCode(
              email: request.email,
              challengeId: challengeId,
              code: code,
              consents: request.consents,
            );
        await ref.read(sessionProvider.notifier).start(session.token);
        if (mounted) context.go('/home');
      });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final expired = ref.watch(sessionProvider).value?.guestExpired ?? false;
    final request = _request;
    final taken = _taken;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.saveProgress)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(expired ? l10n.guestExpiredIntro : l10n.saveProgressIntro),
            const SizedBox(height: 16),
            if (request == null)
              EmailForm(onCodeSent: (sent) => setState(() => _request = sent))
            else ...[
              CodeForm(
                request: request,
                onVerify: (challengeId, code) =>
                    _save(request, challengeId, code),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _request = null;
                  _taken = null;
                }),
                child: Text(l10n.useAnotherEmail),
              ),
              if (taken != null) ...[
                const SizedBox(height: 16),
                Text(l10n.existingAccountWarning),
                const SizedBox(height: 8),
                errorText(),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => _signInExisting(request, taken),
                  child: Text(l10n.signInExisting),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
