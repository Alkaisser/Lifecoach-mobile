import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/api/api.dart';
import '../../core/outbox.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/unit_label.dart';
import '../areas/areas.dart';
import '../auth/api_action.dart';
import '../voice/voice_input.dart';
import 'draft_card.dart';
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

enum _Mode { text, voice, manual }

/// What was saved, for the card that follows the save.
class _Saved {
  final items = <String>[];
  var offline = false;
}

class _RecordScreenState extends ConsumerState<RecordScreen> with ApiAction {
  final _phrase = TextEditingController();
  final _drafts = <RecordDraft>[];
  Interpretation? _interpretation;
  _Mode _mode = _Mode.text;

  /// The proposal's rows are open for correction.
  bool _correcting = false;

  /// Set once every record is saved; the card replaces the form.
  _Saved? _saved;
  final _progress = _Saved();

  bool get _manual => _mode == _Mode.manual;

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
    _drafts
      ..clear()
      ..addAll(drafts);
  }

  void _setMode(_Mode mode) {
    if (mode == _mode) return;
    setState(() {
      if (mode == _Mode.manual) {
        _interpretation = null;
        _correcting = false;
        _replaceDrafts([RecordDraft(start: DateTime.now())]);
      } else if (_manual) {
        _replaceDrafts(const []);
      }
      _mode = mode;
    });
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
      if (_manual) _mode = _Mode.text;
      _draftsEngine = sttEngine;
      _interpretation = result;
      _correcting = false;
      _replaceDrafts(result.events.map(RecordDraft.proposed));
    });
  });

  String _item(AppLocalizations l10n, List<Area> areas, RecordDraft draft) {
    final area = areas.where((area) => area.id == draft.areaId).firstOrNull;
    final text = draft.value.text.trim();
    final amount = text.isEmpty
        ? ''
        : ' $text ${unitLabel(l10n, draft.unit, double.tryParse(text.replaceAll(',', '.')))}';
    return '${area?.name ?? ''}$amount';
  }

  /// Saved records leave the list, so a retry only sends the others.
  Future<void> _save() => run(() async {
    final api = ref.read(apiClientProvider);
    final outbox = ref.read(outboxProvider);
    final l10n = AppLocalizations.of(context);
    final areas = ref.read(areasProvider).value ?? const <Area>[];
    for (final draft in [..._drafts]) {
      final item = _item(l10n, areas, draft);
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
        _progress.offline = true;
      }
      if (!mounted) return;
      setState(() => _drafts.remove(draft));
      _progress.items.add(item);
      refreshProgress(ref);
    }
    if (!mounted) return;
    setState(() {
      _saved = _Saved()
        ..items.addAll(_progress.items)
        ..offline = _progress.offline;
      _progress
        ..items.clear()
        ..offline = false;
    });
  });

  void _newRecord() => setState(() {
    _saved = null;
    _phrase.clear();
    _sttEngine = null;
    _interpretation = null;
    _correcting = false;
    _mode = _Mode.text;
    _replaceDrafts(const []);
  });

  Widget _modes(AppLocalizations l10n) => SegmentedButton<_Mode>(
    key: const ValueKey('modes'),
    style: const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(0, 48))),
    showSelectedIcon: false,
    segments: [
      ButtonSegment(value: _Mode.text, label: Text(l10n.recordModeText)),
      ButtonSegment(value: _Mode.voice, label: Text(l10n.recordModeVoice)),
      ButtonSegment(value: _Mode.manual, label: Text(l10n.recordModeManual)),
    ],
    selected: {_mode},
    onSelectionChanged: (modes) => _setMode(modes.first),
  );

  Widget _phraseField(AppLocalizations l10n, AppTokens tokens) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: tokens.line),
    );
    return TextField(
      key: const ValueKey('phrase'),
      controller: _phrase,
      minLines: 4,
      maxLines: 8,
      maxLength: 2000,
      keyboardType: TextInputType.multiline,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        hintText: l10n.recordHint,
        counterText: '',
        filled: true,
        fillColor: tokens.surface,
        contentPadding: const EdgeInsets.all(12),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: tokens.accent, width: 2),
        ),
      ),
      onChanged: (text) => setState(() {
        if (text.isEmpty) _sttEngine = null;
      }),
    );
  }

  /// The coach's reading of the phrase, one row per separate record.
  Widget _proposal(AppLocalizations l10n, AppTokens tokens, List<Area> areas) {
    final question = _interpretation?.question;
    return Card(
      key: const ValueKey('proposal'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.labelProposal,
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            if (_drafts.isNotEmpty)
              Text(
                l10n.proposalIntro(_drafts.length),
                style: tokens.kairosVoice,
              ),
            if (question != null) ...[
              const SizedBox(height: 8),
              Text(question, style: tokens.kairosVoice),
            ],
            if (question == null && _interpretation?.events.isEmpty == true)
              Text(l10n.nothingToRecord, style: tokens.kairosVoice),
            for (final (index, draft) in _drafts.indexed) ...[
              if (index > 0) const Divider(height: 1),
              DraftRow(
                key: ObjectKey(draft),
                draft: draft,
                areas: areas,
                index: index,
                editing: _correcting,
                onChanged: () => setState(() {}),
                onRemove: () => setState(() => _drafts.remove(draft)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _savedCard(AppLocalizations l10n, _Saved saved) {
    final text = Theme.of(context).textTheme;
    return Column(
      key: const ValueKey('saved'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Chip(label: Text(l10n.saved)),
                const SizedBox(height: 8),
                Text(
                  l10n.savedSummary(saved.items.length, saved.items.join(', ')),
                  style: text.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  saved.offline ? l10n.savedOnPhoneNote : l10n.savedSyncedNote,
                  style: text.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: _newRecord,
          child: Text(l10n.newRecord),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final areas = ref.watch(areasProvider).value ?? const <Area>[];
    final saved = _saved;
    final proposed = !_manual && _interpretation != null;
    final big = FilledButton.styleFrom(minimumSize: const Size(0, 48));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.record)),
      // Not a lazy list: every draft stays mounted while scrolling.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: saved != null
            ? _savedCard(l10n, saved)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _modes(l10n),
                  const SizedBox(height: 12),
                  if (_manual)
                    for (final (index, draft) in _drafts.indexed)
                      DraftCard(
                        key: ObjectKey(draft),
                        draft: draft,
                        areas: areas,
                        index: index,
                        onChanged: () => setState(() {}),
                      )
                  else ...[
                    if (_mode == _Mode.voice) VoiceInput(onTranscript: _heard),
                    _phraseField(l10n, tokens),
                    const SizedBox(height: 12),
                    FilledButton(
                      style: big,
                      onPressed: busy || _phrase.text.trim().isEmpty
                          ? null
                          : _interpret,
                      child: Text(l10n.interpret),
                    ),
                  ],
                  if (busy) const LinearProgressIndicator(),
                  if (proposed) ...[
                    const SizedBox(height: 12),
                    _proposal(l10n, tokens, areas),
                  ],
                  errorText(),
                  if (_drafts.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    FilledButton(
                      style: big,
                      onPressed: busy || !_drafts.every((d) => d.isValid)
                          ? null
                          : _save,
                      child: Text(l10n.saveRecords(_drafts.length)),
                    ),
                    if (proposed) ...[
                      const SizedBox(height: 8),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                        ),
                        onPressed: busy
                            ? null
                            : () => setState(() => _correcting = !_correcting),
                        child: Text(_correcting ? l10n.done : l10n.correct),
                      ),
                    ],
                  ],
                ],
              ),
      ),
    );
  }
}
