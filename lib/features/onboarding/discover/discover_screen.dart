import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/api/api.dart';
import '../../../l10n/app_localizations.dart';
import '../../areas/areas.dart';
import '../../auth/api_action.dart';
import '../../record/progress_refresh.dart';
import '../../voice/voice_input.dart';

/// Two questions, then Kairos proposes areas. Nothing is followed until the
/// user accepts, and choosing by hand is always one tap away.
class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen>
    with ApiAction {
  final _field = TextEditingController();
  final _answers = <String>[];
  CoachMessage? _reply;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _next() {
    setState(() {
      _answers.add(_field.text.trim());
      _field.clear();
    });
    if (_answers.length == 2) _ask();
  }

  Future<void> _ask() => run(() async {
    final l10n = AppLocalizations.of(context);
    final exchange = await ref
        .read(apiClientProvider)
        .sendCoachMessage(
          l10n.discoverRequest(_answers[0], _answers[1]),
          channel: 'onboarding',
        );
    if (mounted) setState(() => _reply = exchange.reply);
  });

  Future<void> _accept(Proposal proposal) => run(() async {
    await ref.read(apiClientProvider).answerProposal(proposal.id, accept: true);
    if (!mounted) return;
    ref.invalidate(areasProvider);
    refreshProgress(ref);
    context.pushReplacement('/onboarding/depth');
  });

  List<Widget> _question(AppLocalizations l10n) {
    final (question, suggestions) = _answers.isEmpty
        ? (
            l10n.discoverQuestionWish,
            [
              l10n.discoverSleep,
              l10n.discoverMove,
              l10n.discoverLearn,
              l10n.discoverOrder,
              l10n.discoverUnsure,
            ],
          )
        : (
            l10n.discoverQuestionObstacle,
            [
              l10n.discoverTime,
              l10n.discoverTired,
              l10n.discoverStart,
              l10n.discoverVaries,
            ],
          );
    return [
      Text(
        l10n.discoverHint,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 12),
      Text(question, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final suggestion in suggestions)
            ActionChip(
              label: Text(suggestion),
              onPressed: () => setState(() => _field.text = suggestion),
            ),
        ],
      ),
      TextField(
        controller: _field,
        maxLength: 500,
        maxLines: null,
        decoration: InputDecoration(hintText: l10n.yourAnswer),
        onChanged: (_) => setState(() {}),
      ),
      VoiceInput(
        key: ValueKey(_answers.length),
        onTranscript: (text, _) => setState(() => _field.text = text),
      ),
      FilledButton(
        onPressed: _field.text.trim().isEmpty ? null : _next,
        child: Text(l10n.continueAction),
      ),
    ];
  }

  List<Widget> _answered(AppLocalizations l10n) {
    final reply = _reply;
    final proposal = reply?.proposal;
    return [
      if (busy) const LinearProgressIndicator(),
      if (reply != null)
        Text(
          reply.text,
          style: Theme.of(context).extension<AppTokens>()!.kairosVoice,
        ),
      for (final name in proposal?.changes ?? const <String>[])
        ListTile(leading: const Icon(Icons.add), title: Text(name)),
      errorText(),
      if (reply == null && !busy)
        TextButton(onPressed: _ask, child: Text(l10n.tryAgain)),
      if (proposal != null)
        FilledButton(
          onPressed: busy ? null : () => _accept(proposal),
          child: Text(l10n.followTheseAreas),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.discoverTogether),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(l10n.stepOf((_answers.length + 1).clamp(1, 3), 3)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          ...(_answers.length < 2 ? _question(l10n) : _answered(l10n)),
          TextButton(
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go('/onboarding/areas'),
            child: Text(l10n.chooseMyself),
          ),
        ],
      ),
    );
  }
}
