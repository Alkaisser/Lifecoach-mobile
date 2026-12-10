import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../areas/areas.dart';
import '../auth/error_messages.dart';
import '../goals/goals.dart';
import '../metrics/metrics.dart';
import '../record/progress_refresh.dart';

final coachChatProvider =
    AsyncNotifierProvider.autoDispose<CoachChat, List<CoachMessage>>(
      CoachChat.new,
      retry: noRetry,
    );

/// The conversation with Kairos, oldest first.
class CoachChat extends AsyncNotifier<List<CoachMessage>> {
  @override
  Future<List<CoachMessage>> build() =>
      ref.watch(apiClientProvider).coachMessages();

  Future<CoachExchange> send(
    String text, {
    String channel = 'text',
    String? sttEngine,
  }) async {
    final exchange = await ref
        .read(apiClientProvider)
        .sendCoachMessage(text, channel: channel, sttEngine: sttEngine);
    if (ref.mounted) {
      state = AsyncData([...?state.value, exchange.message, exchange.reply]);
    }
    return exchange;
  }

  void replaceProposal(Proposal proposal) => state = AsyncData([
    for (final message in state.value ?? const <CoachMessage>[])
      message.proposal?.id == proposal.id
          ? message.withProposal(proposal)
          : message,
  ]);
}

/// Accepts or rejects what Kairos proposed. Only accepting changes data.
Future<void> answerProposal(
  WidgetRef ref,
  String id, {
  required bool accept,
}) async {
  final proposal = await ref
      .read(apiClientProvider)
      .answerProposal(id, accept: accept);
  if (!ref.context.mounted) return;
  ref.read(coachChatProvider.notifier).replaceProposal(proposal);
  if (!accept) return;
  ref.invalidate(areasProvider);
  ref.invalidate(goalsProvider);
  ref.invalidate(metricsProvider);
  refreshProgress(ref);
}

String coachError(AppLocalizations l10n, ApiException error) =>
    error.code == 'network' ? l10n.coachOffline : errorMessage(l10n, error);
