import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import 'coach.dart';
import 'message_bubble.dart';

/// The text chat with Kairos. It needs a connection.
class CoachScreen extends ConsumerStatefulWidget {
  const CoachScreen({super.key});

  @override
  ConsumerState<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends ConsumerState<CoachScreen> {
  final _field = TextEditingController();

  /// The message waiting for a reply.
  String? _sending;
  ApiException? _failure;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    if (_sending != null || text.isEmpty) return;
    setState(() {
      _sending = text;
      _failure = null;
      _field.clear();
    });
    try {
      await ref.read(coachChatProvider.notifier).send(text);
    } on ApiException catch (error) {
      if (!mounted) return;
      _failure = error;
      _field.text = text;
    }
    if (mounted) setState(() => _sending = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sending = _sending;
    final failure = _failure;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabCoach),
        actions: [
          IconButton(
            tooltip: l10n.voiceMode,
            icon: const Icon(Icons.mic),
            onPressed: () => context.push('/coach/voice'),
          ),
        ],
      ),
      body: AsyncView(
        value: ref.watch(coachChatProvider),
        onRetry: () => ref.invalidate(coachChatProvider),
        describe: coachError,
        builder: (messages) => Column(
          children: [
            Expanded(
              // Reversed: it stays at the latest message.
              child: ListView(
                reverse: true,
                padding: const EdgeInsets.all(12),
                children: [
                  if (sending != null) Text(l10n.kairosTyping),
                  if (sending != null) UserBubble(sending),
                  for (final message in messages.reversed)
                    MessageBubble(message, key: ValueKey(message.id)),
                ],
              ),
            ),
            if (failure != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  coachError(l10n, failure),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Wrap(
              spacing: 8,
              children: [
                for (final prompt in [l10n.askMyWeek, l10n.askWhatToTry])
                  ActionChip(
                    label: Text(prompt),
                    onPressed: sending == null ? () => _send(prompt) : null,
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: TextField(
                controller: _field,
                minLines: 1,
                maxLines: 4,
                maxLength: 2000,
                decoration: InputDecoration(
                  hintText: l10n.coachHint,
                  counterText: '',
                  suffixIcon: IconButton(
                    tooltip: l10n.send,
                    icon: const Icon(Icons.send),
                    onPressed: sending == null
                        ? () => _send(_field.text.trim())
                        : null,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
