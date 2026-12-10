import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import 'api_action.dart';

/// A code that was emailed and is waiting to be verified.
class CodeRequest {
  const CodeRequest({
    required this.email,
    required this.consents,
    required this.challenge,
  });

  final String email;
  final Consents consents;
  final CodeChallenge challenge;
}

/// Email and consents; asks for a code only with terms and privacy accepted.
class EmailForm extends ConsumerStatefulWidget {
  const EmailForm({required this.onCodeSent, super.key});

  final void Function(CodeRequest request) onCodeSent;

  @override
  ConsumerState<EmailForm> createState() => _EmailFormState();
}

class _EmailFormState extends ConsumerState<EmailForm> with ApiAction {
  final _email = TextEditingController();
  bool _terms = false;
  bool _privacy = false;
  bool _news = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() => run(() async {
    final email = _email.text.trim();
    final consents = Consents(terms: _terms, privacy: _privacy, news: _news);
    final challenge = await ref
        .read(apiClientProvider)
        .requestEmailCode(email, consents);
    if (!mounted) return;
    widget.onCodeSent(
      CodeRequest(email: email, consents: consents, challenge: challenge),
    );
  });

  Widget _consent(String label, bool value, void Function(bool) onChanged) {
    return CheckboxListTile(
      title: Text(label),
      value: value,
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      onChanged: (checked) => setState(() => onChanged(checked ?? false)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ready = _terms && _privacy && _email.text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          autocorrect: false,
          decoration: InputDecoration(labelText: l10n.email),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        _consent(l10n.acceptTerms, _terms, (value) => _terms = value),
        _consent(l10n.acceptPrivacy, _privacy, (value) => _privacy = value),
        _consent(l10n.acceptNews, _news, (value) => _news = value),
        const SizedBox(height: 16),
        errorText(),
        FilledButton(
          onPressed: busy || !ready ? null : _send,
          child: Text(l10n.sendCode),
        ),
      ],
    );
  }
}
