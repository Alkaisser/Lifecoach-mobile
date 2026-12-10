import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import 'code_form.dart';
import 'email_form.dart';
import 'session.dart';

class CodeScreen extends ConsumerWidget {
  const CodeScreen({required this.request, super.key});

  final CodeRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).codeTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: CodeForm(
          request: request,
          onVerify: (challengeId, code) async {
            final session = await ref
                .read(apiClientProvider)
                .verifyEmailCode(
                  email: request.email,
                  challengeId: challengeId,
                  code: code,
                  consents: request.consents,
                );
            await ref
                .read(sessionProvider.notifier)
                .start(session.token, isNew: session.created);
          },
        ),
      ),
    );
  }
}
