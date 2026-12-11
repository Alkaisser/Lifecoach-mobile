import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/unit_label.dart';
import '../profile/settings.dart';
import '../record/record_row.dart';
import 'areas.dart';
import 'metric_chart.dart';

/// One area in three levels of detail over the same data. It starts at the
/// default depth of the user, never at the analytical one (AC-28).
class AreaScreen extends ConsumerStatefulWidget {
  const AreaScreen({required this.areaId, super.key});

  final String areaId;

  @override
  ConsumerState<AreaScreen> createState() => _AreaScreenState();
}

class _AreaScreenState extends ConsumerState<AreaScreen> {
  /// The days the API sends at each level that draws charts.
  static const _ranges = {
    DetailLevel.functional: [7, 28],
    DetailLevel.analytical: [7, 28, 90],
  };

  /// Null shows the default depth.
  DetailLevel? _chosen;

  /// Null shows every day of the level.
  int? _range;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final level =
        _chosen ??
        DetailLevel.values.byName(
          ref.watch(settingsProvider).value?.defaultDepth ?? 'essential',
        );
    final provider = areaDetailProvider((widget.areaId, level));
    final detail = ref.watch(provider);
    final ranges = _ranges[level];
    return Scaffold(
      appBar: AppBar(title: Text(detail.value?.area.name ?? '')),
      body: Column(
        children: [
          SegmentedButton<DetailLevel>(
            showSelectedIcon: false,
            segments: [
              for (final (level, label) in [
                (DetailLevel.essential, l10n.depthEssential),
                (DetailLevel.functional, l10n.depthFunctional),
                (DetailLevel.analytical, l10n.depthAnalytic),
              ])
                ButtonSegment(value: level, label: Text(label)),
            ],
            selected: {level},
            onSelectionChanged: (selected) => setState(() {
              _chosen = selected.single;
              _range = null;
            }),
          ),
          if (ranges != null)
            Wrap(
              spacing: 8,
              children: [
                for (final days in ranges)
                  ChoiceChip(
                    label: Text(l10n.lastDays(days)),
                    selected: (_range ?? ranges.last) == days,
                    onSelected: (_) => setState(() => _range = days),
                  ),
              ],
            ),
          Expanded(
            child: AsyncView(
              value: detail,
              onRetry: () => ref.invalidate(provider),
              builder: (data) => ListView(
                children: [
                  ListTile(
                    title: Text(trendLabel(l10n, data.trend)),
                    subtitle: Text(l10n.daysWithData(data.daysWithData)),
                  ),
                  for (final metric in data.metrics)
                    _MetricSummary(metric, range: _range),
                  if (data.records.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(l10n.latestRecords),
                          for (final record in data.records)
                            RecordRow(
                              record,
                              onCorrected: () => ref.invalidate(provider),
                            ),
                        ],
                      ),
                    ),
                  ListTile(
                    leading: const Icon(Icons.tune),
                    title: Text(l10n.metricsTitle),
                    onTap: () => context.push('/metrics/${widget.areaId}'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricSummary extends StatelessWidget {
  const _MetricSummary(this.metric, {this.range});

  final AreaMetric metric;
  final int? range;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = metric.weekTotal;
    final days = metric.days;
    final formula = metric.formula;
    return ListTile(
      title: Text(metric.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            total == null
                ? l10n.noDataThisWeek
                : l10n.weekTotal(
                    NumberFormat.decimalPattern(l10n.localeName).format(total),
                    unitLabel(l10n, metric.unit, total),
                  ),
          ),
          if (days.isNotEmpty)
            MetricChart(
              days.sublist(
                days.length - (range ?? days.length).clamp(0, days.length),
              ),
            ),
          if (formula != null)
            Text(
              '${l10n.metricFormula(formula.version)}: ${formula.expression}',
            ),
        ],
      ),
    );
  }
}
