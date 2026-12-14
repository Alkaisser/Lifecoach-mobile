import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../areas/areas.dart';
import '../auth/api_action.dart';
import 'metric_sheet.dart';
import 'metrics.dart';

/// The metrics of an area. Only the ones the user switches on are active.
class MetricsScreen extends ConsumerStatefulWidget {
  const MetricsScreen({required this.areaId, super.key});

  final String areaId;

  @override
  ConsumerState<MetricsScreen> createState() => _MetricsScreenState();
}

class _MetricsScreenState extends ConsumerState<MetricsScreen> with ApiAction {
  Future<void> _activate(Metric metric, bool active) => run(() async {
    await ref.read(apiClientProvider).activateMetric(metric.id, active: active);
    if (!mounted) return;
    ref.invalidate(metricsProvider);
    ref.invalidate(areaDetailProvider);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final catalog = metricsProvider(widget.areaId);
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (ref
            .watch(areasProvider)
            .value
            ?.where((area) => area.id == widget.areaId)
            .firstOrNull) {
          final area? => l10n.metricsOfArea(area.name),
          null => l10n.metricsTitle,
        }),
      ),
      body: AsyncView(
        value: ref.watch(catalog),
        onRetry: () => ref.invalidate(catalog),
        builder: (metrics) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: errorText(),
            ),
            if (metrics.isEmpty) ListTile(title: Text(l10n.noMetrics)),
            if (metrics.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  l10n.metricsActiveCount(
                    metrics.where((metric) => metric.active).length,
                    metrics.length,
                  ),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            for (final metric in metrics)
              ListTile(
                title: Text(metric.name),
                subtitle: Text(metric.description),
                trailing: Switch(
                  value: metric.active,
                  onChanged: busy
                      ? null
                      : (active) => _activate(metric, active),
                ),
                onTap: () => showMetricSheet(context, metric.id),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.metricsNoPast,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
