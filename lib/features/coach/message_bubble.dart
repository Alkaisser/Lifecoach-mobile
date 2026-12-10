import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../auth/api_action.dart';
import 'coach.dart';
import 'why/why_link.dart';

/// What the user said, or a reply of Kairos with its label.
class MessageBubble extends StatelessWidget {
  const MessageBubble(this.message, {super.key});

  final CoachMessage message;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tokens = theme.extension<AppTokens>()!;
    if (message.role == 'user') return UserBubble(message.text);
    final label = switch (message.label) {
      'observation' => l10n.labelObservation,
      'hypothesis' => l10n.labelHypothesis,
      'proposal' => l10n.labelProposal,
      _ => null,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label != null) Text(label, style: theme.textTheme.labelMedium),
            Text(message.text, style: tokens.kairosVoice),
            if (message.insightId case final insightId?) WhyLink(insightId),
            if (message.proposal case final proposal?)
              _ProposalActions(proposal, key: ValueKey(proposal.id)),
          ],
        ),
      ),
    );
  }
}

class UserBubble extends StatelessWidget {
  const UserBubble(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    return Align(
      alignment: Alignment.centerRight,
      child: Card(
        color: tokens.bubble,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(text, style: TextStyle(color: tokens.onBubble)),
        ),
      ),
    );
  }
}

class _ProposalActions extends ConsumerStatefulWidget {
  const _ProposalActions(this.proposal, {super.key});

  final Proposal proposal;

  @override
  ConsumerState<_ProposalActions> createState() => _ProposalActionsState();
}

class _ProposalActionsState extends ConsumerState<_ProposalActions>
    with ApiAction {
  Future<void> _answer({required bool accept}) =>
      run(() => answerProposal(ref, widget.proposal.id, accept: accept));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final proposal = widget.proposal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final change in proposal.changes)
          Row(
            children: [
              const Icon(Icons.add, size: 16),
              const SizedBox(width: 4),
              Flexible(child: Text(change)),
            ],
          ),
        errorText(),
        if (proposal.status == 'pending')
          Wrap(
            spacing: 8,
            children: [
              FilledButton(
                onPressed: busy ? null : () => _answer(accept: true),
                child: Text(l10n.accept),
              ),
              TextButton(
                onPressed: busy ? null : () => _answer(accept: false),
                child: Text(l10n.reject),
              ),
            ],
          )
        else
          Text(
            proposal.status == 'accepted'
                ? l10n.proposalAccepted
                : l10n.proposalRejected,
          ),
      ],
    );
  }
}
