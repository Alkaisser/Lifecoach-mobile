import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/unit_label.dart';
import '../areas/areas.dart';
import '../auth/api_action.dart';
import 'draft_card.dart';
import 'progress_refresh.dart';
import 'record_draft.dart';

final _historyProvider = FutureProvider.autoDispose
    .family<RecordHistory, String>(
      (ref, id) => ref.watch(apiClientProvider).getRecord(id),
      retry: noRetry,
    );

/// Corrects a saved record with a new version; the previous ones are kept.
class CorrectRecordScreen extends ConsumerWidget {
  const CorrectRecordScreen({required this.recordId, super.key});

  final String recordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = _historyProvider(recordId);
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).correctRecord)),
      body: AsyncView(
        value: ref.watch(history),
        onRetry: () => ref.invalidate(history),
        builder: _CorrectionForm.new,
      ),
    );
  }
}

class _CorrectionForm extends ConsumerStatefulWidget {
  const _CorrectionForm(this.history);

  final RecordHistory history;

  @override
  ConsumerState<_CorrectionForm> createState() => _CorrectionFormState();
}

class _CorrectionFormState extends ConsumerState<_CorrectionForm>
    with ApiAction {
  late final RecordDraft _draft;

  @override
  void initState() {
    super.initState();
    final record = widget.history.record;
    _draft = RecordDraft(
      areaId: record.areaId,
      unit: record.unit,
      start: record.occurredStart,
      end: record.occurredEnd,
      originalValue: record.value,
      originalState: record.knowledgeState,
      sourceSpan: record.sourceSpan,
      payload: record.payload,
    );
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() => run(() async {
    await ref
        .read(apiClientProvider)
        .correctRecord(
          widget.history.record.id,
          _draft.toRecord(source: 'manual', isNew: false),
        );
    if (!mounted) return;
    refreshProgress(ref);
    context.pop();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final number = NumberFormat.decimalPattern(l10n.localeName);
    final previous = widget.history.versions.skip(1);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DraftCard(
            draft: _draft,
            areas: ref.watch(areasProvider).value ?? const [],
            index: 0,
            onChanged: () => setState(() {}),
          ),
          errorText(),
          FilledButton(
            onPressed: busy || !_draft.isValid ? null : _save,
            child: Text(l10n.save),
          ),
          if (previous.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(l10n.previousVersions),
            for (final version in previous)
              Text(
                '${version.version}. ${version.localDate ?? l10n.unknownWhen}: '
                '${version.value == null ? l10n.unknownValue : '${number.format(version.value)} ${unitLabel(l10n, version.unit, version.value)}'}',
              ),
          ],
        ],
      ),
    );
  }
}
