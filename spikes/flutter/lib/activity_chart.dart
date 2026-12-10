import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

/// Datos de ejemplo de 14 días; `null` es un día sin datos.
const sampleDays = <double?>[3, 4, 2, null, 5, 4, 6, 3, null, 4, 5, 7, 6, 5];

class ActivityChart extends StatelessWidget {
  const ActivityChart({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: 'Actividad de los últimos 14 días',
      child: BarChart(
        BarChartData(
          maxY: 8,
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          barGroups: [
            for (var i = 0; i < sampleDays.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: sampleDays[i] ?? 8,
                    width: 12,
                    color: sampleDays[i] == null ? Colors.transparent : color,
                    borderDashArray: sampleDays[i] == null ? [4, 4] : null,
                    borderSide: sampleDays[i] == null ? BorderSide(color: color) : BorderSide.none,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
