import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api.dart';
import '../../../l10n/app_localizations.dart';
import '../../voice/voice_input.dart';
import '../coach.dart';
import '../message_bubble.dart';
import 'orb.dart';

/// Talking with Kairos: it listens, shows what it heard and answers in text.
/// Both messages are part of the chat.
class VoiceModeScreen extends ConsumerStatefulWidget {
  const VoiceModeScreen({super.key});

  @override
  ConsumerState<VoiceModeScreen> createState() => _VoiceModeScreenState();
}

class _VoiceModeScreenState extends ConsumerState<VoiceModeScreen> {
  ({String text, String sttEngine})? _heard;
  CoachMessage? _reply;
  ApiException? _failure;

  Future<void> _ask(String text, String sttEngine) async {
    setState(() {
      _heard = (text: text, sttEngine: sttEngine);
      _reply = null;
      _failure = null;
    });
    try {
      final exchange = await ref
          .read(coachChatProvider.notifier)
          .send(text, channel: 'voice', sttEngine: sttEngine);
      if (mounted) setState(() => _reply = exchange.reply);
    } on ApiException catch (error) {
      if (mounted) setState(() => _failure = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Keeps the chat alive and follows the answers to its proposals.
    final messages = ref.watch(coachChatProvider).value;
    final heard = _heard;
    final failure = _failure;
    final reply =
        messages?.where((message) => message.id == _reply?.id).firstOrNull ??
        _reply;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.voiceMode)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (heard != null) UserBubble(heard.text),
          if (heard != null && reply == null && failure == null)
            Text(l10n.kairosTyping),
          if (reply != null) MessageBubble(reply, key: ValueKey(reply.id)),
          if (failure != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                coachError(l10n, failure),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
            TextButton(
              onPressed: () => _ask(heard!.text, heard.sttEngine),
              child: Text(l10n.tryAgain),
            ),
          ],
          VoiceInput(onTranscript: _ask, orb: Orb.new),
        ],
      ),
    );
  }
}
