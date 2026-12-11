import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/async_view.dart';
import '../../../app/theme.dart';
import '../../../core/api/api.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/unit_label.dart';

final _explanationProvider = FutureProvider.autoDispose
    .family<Explanation, String>(
      (ref, id) => ref.watch(apiClientProvider).explainInsight(id),
      retry: noRetry,
    );

/// The evidence of an insight, in five steps down to where each record came
/// from.
class WhyScreen extends ConsumerWidget {
  const WhyScreen({required this.insightId, super.key});

  final String insightId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = _explanationProvider(insightId);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.whyDoISayIt)),
      body: AsyncView(
        value: ref.watch(provider),
        onRetry: () => ref.invalidate(provider),
        builder: (explanation) => _Steps(explanation),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps(this.explanation);

  final Explanation explanation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final number = NumberFormat.decimalPattern(l10n.localeName);
    String amount(double? value, String? unit) => value == null
        ? l10n.unknownValue
        : '${number.format(value)} ${unitLabel(l10n, unit, value)}'.trim();
    final records = explanation.records;
    final steps = <(String, List<Widget>)>[
      (
        l10n.whyPeriod,
        [Text('${explanation.periodFrom} – ${explanation.periodTo}')],
      ),
      (
        l10n.metricsTitle,
        [
          for (final metric in explanation.metrics) ...[
            Text('${metric.name}: ${amount(metric.total, metric.unit)}'),
            Text(l10n.whyDaysWithData(metric.daysWithData)),
          ],
        ],
      ),
      (
        l10n.whyCalculation,
        [
          for (final metric in explanation.metrics)
            Text(
              '${metric.name}. '
              '${l10n.metricFormula(metric.formula.version)}: '
              '${metric.formula.expression}',
            ),
        ],
      ),
      (
        l10n.whyRecords,
        [
          for (final record in records)
            ListTile(
              title: Text(
                '${record.areaName}: ${amount(record.value, record.unit)}',
              ),
              subtitle: Text(record.localDate ?? l10n.unknownWhen),
            ),
        ],
      ),
      (
        l10n.whyOrigin,
        [
          for (final record in records)
            ListTile(
              title: Text(
                '${_channel(l10n, record.source)} · '
                '${_provenance(l10n, record.provenance)}',
              ),
              subtitle: Text(
                [
                  '${record.areaName}, ${record.localDate ?? l10n.unknownWhen}',
                  if (record.sourceSpan case final span?) '«$span»',
                ].join('\n'),
              ),
            ),
        ],
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          explanation.label == 'hypothesis'
              ? l10n.labelHypothesis
              : l10n.labelObservation,
          style: Theme.of(context).textTheme.labelMedium,
        ),
        Text(
          explanation.text,
          style: Theme.of(context).extension<AppTokens>()!.kairosVoice,
        ),
        Text(
          l10n.whyConfidence(
            NumberFormat.percentPattern(l10n.localeName)
                .format(explanation.confidence),
          ),
        ),
        if (explanation.associationOnly) Text(l10n.whyAssociationOnly),
        for (final (index, (title, content)) in steps.indexed)
          ExpansionTile(
            title: Text('${index + 1}. $title'),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            childrenPadding: const EdgeInsets.symmetric(horizontal: 16),
            children: content,
          ),
      ],
    );
  }

  String _channel(AppLocalizations l10n, String source) => switch (source) {
    'voice' => l10n.channelVoice,
    'manual' => l10n.channelManual,
    _ => l10n.channelText,
  };

  String _provenance(AppLocalizations l10n, String provenance) =>
      switch (provenance) {
        'inferred_confirmed' => l10n.provenanceInferred,
        'corrected' => l10n.provenanceCorrected,
        _ => l10n.provenanceDeclared,
      };
}
