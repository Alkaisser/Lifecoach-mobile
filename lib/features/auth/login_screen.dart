import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'email_form.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).signIn)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: EmailForm(
          onCodeSent: (request) => context.push('/code', extra: request),
        ),
      ),
    );
  }
}
