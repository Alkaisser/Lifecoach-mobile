import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';

/// A bar per day. A day without data is a dashed outline, never a zero.
class MetricChart extends StatelessWidget {
  const MetricChart(this.days, {super.key});

  final List<MetricDay> days;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final highest = days.fold(0.0, (top, day) => max(top, day.value ?? 0));
    final top = highest == 0 ? 1.0 : highest;
    final summary = l10n.chartSummary(
      days.where((day) => day.value != null).length,
      days.length,
    );

    BarChartRodData rod(MetricDay day, double width) => day.value == null
        ? BarChartRodData(
            toY: top / 5,
            width: width,
            color: Colors.transparent,
            borderSide: BorderSide(color: colors.onSurfaceVariant),
            borderDashArray: const [2, 2],
          )
        : BarChartRodData(toY: day.value!, width: width, color: colors.primary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 120,
          child: ExcludeSemantics(
            child: LayoutBuilder(
              builder: (context, constraints) => BarChart(
                BarChartData(
                  minY: 0,
                  maxY: top,
                  alignment: BarChartAlignment.spaceBetween,
                  titlesData: const FlTitlesData(show: false),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barTouchData: const BarTouchData(enabled: false),
                  barGroups: [
                    for (final (index, day) in days.indexed)
                      BarChartGroupData(
                        x: index,
                        barRods: [
                          rod(day, constraints.maxWidth / days.length * 0.7),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Text(summary, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
