import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Muestra el porcentaje de fotogramas que superan el presupuesto de la pantalla.
/// Sirve para comprobar el objetivo de menos del 5 % en un build de release. Toca para reiniciar.
class FrameStats extends StatefulWidget {
  const FrameStats({super.key});

  @override
  State<FrameStats> createState() => _FrameStatsState();
}

class _FrameStatsState extends State<FrameStats> {
  int _total = 0;
  int _janky = 0;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }

  void _onTimings(List<FrameTiming> timings) {
    final rate = View.of(context).display.refreshRate;
    final budget = Duration(microseconds: (1e6 / (rate > 0 ? rate : 60)).round());
    setState(() {
      for (final t in timings) {
        _total++;
        if (t.buildDuration > budget || t.rasterDuration > budget) _janky++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final percent = _total == 0 ? 0.0 : 100 * _janky / _total;
    return TextButton(
      onPressed: () => setState(() => _total = _janky = 0),
      child: Text('jank ${percent.toStringAsFixed(1)} % / $_total'),
    );
  }
}
