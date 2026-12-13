import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../core/outbox.dart';
import '../../l10n/app_localizations.dart';
import '../areas/areas.dart';
import '../auth/api_action.dart';
import '../voice/voice_input.dart';
import '../voice/device_stt.dart';
import 'draft_row.dart';
import 'progress_refresh.dart';
import 'record_draft.dart';

/// The `+` sheet: a phrase becomes proposed records that the user edits and
/// confirms, or the user fills one by hand. Nothing is saved before that.
class RecordScreen extends ConsumerStatefulWidget {
  const RecordScreen({super.key});

  @override
  ConsumerState<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends ConsumerState<RecordScreen> with ApiAction {
  final _phrase = TextEditingController();
  final _drafts = <RecordDraft>[];
  Interpretation? _interpretation;
  bool _manual = false;

  /// The row open for editing; only one at a time.
  RecordDraft? _open;

  /// Set while the phrase comes from the microphone.
  String? _sttEngine;

  /// The one of the phrase the drafts were proposed from.
  String? _draftsEngine;

  @override
  void dispose() {
    _phrase.dispose();
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  void _replaceDrafts(Iterable<RecordDraft> drafts) {
    // The old fields are still mounted until the next frame.
    final old = [..._drafts];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final draft in old) {
        draft.dispose();
      }
    });
    _open = null;
    _drafts
      ..clear()
      ..addAll(drafts);
  }

  void _heard(String text, String sttEngine) {
    setState(() {
      _phrase.text = text;
      _sttEngine = sttEngine;
    });
    _interpret();
  }

  Future<void> _interpret() => run(() async {
    final sttEngine = _sttEngine;
    final result = await ref
        .read(apiClientProvider)
        .interpret(_phrase.text.trim());
    if (!mounted) return;
    setState(() {
      _manual = false;
      _draftsEngine = sttEngine;
      _interpretation = result;
      _replaceDrafts(result.events.map(RecordDraft.proposed));
      // Rows open only when they need the user: no area to summarise yet.
      _open = _drafts.where((draft) => !draft.isValid).firstOrNull;
    });
  });

  void _enterByHand() => setState(() {
    _manual = true;
    _interpretation = null;
    _replaceDrafts([RecordDraft(start: DateTime.now())]);
    _open = _drafts.first;
  });

  /// Saved records leave the list, so a retry only sends the others.
  Future<void> _save() => run(() async {
    final api = ref.read(apiClientProvider);
    final outbox = ref.read(outboxProvider);
    var offline = false;
    for (final draft in [..._drafts]) {
      final body = await api.prepareRecord(
        draft.toRecord(
          source: _manual
              ? 'manual'
              : (_draftsEngine == null ? 'text' : 'voice'),
          provenance: _manual ? 'declared' : 'inferred_confirmed',
          sttEngine: _manual ? null : _draftsEngine,
        ),
      );
      try {
        await api.sendRecord(body);
      } on ApiException catch (error) {
        // Without a network the record waits on the device and is sent later (AC-27).
        if (error.code != 'network') rethrow;
        await outbox.add(body);
        offline = true;
      }
      if (!mounted) return;
      setState(() => _drafts.remove(draft));
      refreshProgress(ref);
    }
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(offline ? l10n.savedOffline : l10n.saved)),
    );
    context.pop();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final areas = ref.watch(areasProvider).value ?? const <Area>[];
    final question = _interpretation?.question;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.record),
        actions: [
          PopupMenuButton<void>(
            tooltip: l10n.moreOptions,
            itemBuilder: (context) => [
              CheckedPopupMenuItem<void>(
                checked: ref.read(useDeviceSttProvider).value ?? false,
                onTap: () => ref
                    .read(useDeviceSttProvider.notifier)
                    .set(!(ref.read(useDeviceSttProvider).value ?? false)),
                child: Text(l10n.useDeviceStt),
              ),
              PopupMenuItem<void>(
                enabled: !busy,
                onTap: _enterByHand,
                child: Text(l10n.enterByHand),
              ),
            ],
          ),
        ],
      ),
      // Not a lazy list: every draft stays mounted while scrolling.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('phrase'),
              controller: _phrase,
              minLines: 1,
              maxLines: 4,
              maxLength: 2000,
              decoration: InputDecoration(hintText: l10n.recordHint),
              onChanged: (text) => setState(() {
                if (text.isEmpty) _sttEngine = null;
              }),
            ),
            VoiceInput(onTranscript: _heard, showDeviceToggle: false),
            FilledButton(
              onPressed: busy || _phrase.text.trim().isEmpty
                  ? null
                  : _interpret,
              child: Text(l10n.review),
            ),
            if (busy) const LinearProgressIndicator(),
            if (question != null) Text(question),
            if (question == null && _interpretation?.events.isEmpty == true)
              Text(l10n.nothingToRecord),
            for (final (index, draft) in _drafts.indexed)
              DraftRow(
                key: ObjectKey(draft),
                draft: draft,
                areas: areas,
                index: index,
                expanded: identical(_open, draft),
                onToggle: () => setState(
                  () => _open = identical(_open, draft) ? null : draft,
                ),
                onChanged: () => setState(() {}),
                onRemove: () => setState(() {
                  _drafts.remove(draft);
                  if (identical(_open, draft)) _open = null;
                }),
              ),
            errorText(),
            if (_drafts.isNotEmpty) const SizedBox(height: 8),
            if (_drafts.isNotEmpty)
              FilledButton(
                onPressed: busy || !_drafts.every((draft) => draft.isValid)
                    ? null
                    : _save,
                child: Text(l10n.saveActivities(_drafts.length)),
              ),
          ],
        ),
      ),
    );
  }
}
