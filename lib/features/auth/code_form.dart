import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import 'api_action.dart';
import 'email_form.dart';

/// Code field with a resend button that waits for the cooldown of the API.
class CodeForm extends ConsumerStatefulWidget {
  const CodeForm({required this.request, required this.onVerify, super.key});

  final CodeRequest request;

  /// Uses the code of the challenge; its [ApiException]s are shown here.
  final Future<void> Function(String challengeId, String code) onVerify;

  @override
  ConsumerState<CodeForm> createState() => _CodeFormState();
}

class _CodeFormState extends ConsumerState<CodeForm> with ApiAction {
  final _code = TextEditingController();
  late CodeChallenge _challenge = widget.request.challenge;
  Timer? _timer;
  int _cooldown = 0;

  @override
  void initState() {
    super.initState();
    _startCooldown(_challenge.resendAfter);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown(Duration duration) {
    _timer?.cancel();
    _cooldown = duration.inSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_cooldown <= 1) timer.cancel();
      setState(() => _cooldown = _cooldown > 0 ? _cooldown - 1 : 0);
    });
  }

  Future<void> _verify() =>
      run(() => widget.onVerify(_challenge.challengeId, _code.text.trim()));

  Future<void> _resend() => run(() async {
    try {
      final challenge = await ref
          .read(apiClientProvider)
          .requestEmailCode(widget.request.email, widget.request.consents);
      if (!mounted) return;
      _challenge = challenge;
      _startCooldown(challenge.resendAfter);
    } on ApiException catch (error) {
      final wait = error.retryAfter;
      if (mounted && wait != null) _startCooldown(wait);
      rethrow;
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final complete = _code.text.trim().length >= _challenge.codeLength;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.codeSentTo(widget.request.email)),
        const SizedBox(height: 16),
        TextField(
          controller: _code,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          maxLength: _challenge.codeLength,
          decoration: InputDecoration(labelText: l10n.code),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        errorText(),
        FilledButton(
          onPressed: busy || !complete ? null : _verify,
          child: Text(l10n.verify),
        ),
        TextButton(
          onPressed: busy || _cooldown > 0 ? null : _resend,
          child: Text(
            _cooldown > 0 ? l10n.resendCodeIn(_cooldown) : l10n.resendCode,
          ),
        ),
      ],
    );
  }
}
