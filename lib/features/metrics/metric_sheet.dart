import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';

final _detailProvider = FutureProvider.autoDispose.family<MetricDetail, String>(
  (ref, id) => ref.watch(apiClientProvider).getMetric(id),
  retry: noRetry,
);

Future<void> showMetricSheet(BuildContext context, String metricId) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => _MetricSheet(metricId),
    );

/// The four layers of a metric: definition, my configuration, formula and the
/// records that feed it (AC-31).
class _MetricSheet extends ConsumerWidget {
  const _MetricSheet(this.metricId);

  final String metricId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final detail = _detailProvider(metricId);
    final number = NumberFormat.decimalPattern(l10n.localeName);
    final title = Theme.of(context).textTheme.titleMedium;
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Text(text, style: title),
    );

    return AsyncView(
      value: ref.watch(detail),
      onRetry: () => ref.invalidate(detail),
      builder: (data) {
        final metric = data.metric;
        return ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            Text(metric.name, style: Theme.of(context).textTheme.titleLarge),
            heading(l10n.metricDefinition),
            Text(metric.description),
            Text(l10n.metricUnit(metric.unit)),
            heading(l10n.metricConfiguration),
            Text(metric.active ? l10n.metricActive : l10n.metricInactive),
            for (final MapEntry(:key, :value) in metric.config.entries)
              Text('$key: $value'),
            heading(l10n.metricFormula(metric.formula.version)),
            Text(metric.formula.expression),
            heading(l10n.metricRecords),
            if (data.records.isEmpty) Text(l10n.noRecords),
            for (final record in data.records)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(record.localDate ?? l10n.unknownValue),
                  Text(
                    record.value == null
                        ? l10n.unknownValue
                        : '${number.format(record.value)} ${record.unit ?? ''}'
                              .trim(),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }
}
