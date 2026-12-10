import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import 'areas.dart';

/// One area, starting at the essential level (AC-28).
class AreaScreen extends ConsumerWidget {
  const AreaScreen({required this.areaId, super.key});

  final String areaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = areaDetailProvider((areaId, DetailLevel.essential));
    final detail = ref.watch(provider);
    return Scaffold(
      appBar: AppBar(title: Text(detail.value?.area.name ?? '')),
      body: AsyncView(
        value: detail,
        onRetry: () => ref.invalidate(provider),
        builder: (data) => ListView(
          children: [
            ListTile(
              title: Text(trendLabel(l10n, data.trend)),
              subtitle: Text(l10n.daysWithData(data.daysWithData)),
            ),
            for (final metric in data.metrics) _MetricSummary(metric),
            ListTile(
              leading: const Icon(Icons.tune),
              title: Text(l10n.metricsTitle),
              onTap: () => context.push('/metrics/$areaId'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricSummary extends StatelessWidget {
  const _MetricSummary(this.metric);

  final AreaMetric metric;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = metric.weekTotal;
    return ListTile(
      title: Text(metric.name),
      subtitle: Text(
        total == null
            ? l10n.noDataThisWeek
            : l10n.weekTotal(
                NumberFormat.decimalPattern(l10n.localeName).format(total),
                metric.unit,
              ),
      ),
    );
  }
}
