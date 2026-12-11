import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/unit_label.dart';
import '../metrics/metrics.dart';
import 'goals.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final names = {
      for (final metric
          in ref.watch(metricsProvider(null)).value ?? const <Metric>[])
        metric.id: metric.name,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.goals)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/goals/new'),
        icon: const Icon(Icons.add),
        label: Text(l10n.newGoal),
      ),
      body: AsyncView(
        value: ref.watch(goalsProvider),
        onRetry: () => ref.invalidate(goalsProvider),
        builder: (goals) => ListView(
          padding: const EdgeInsets.only(bottom: 88),
          children: [
            if (goals.isEmpty) ListTile(title: Text(l10n.noGoals)),
            for (final goal in goals) _GoalTile(goal, names),
          ],
        ),
      ),
    );
  }
}

class _GoalTile extends StatelessWidget {
  const _GoalTile(this.goal, this.metricNames);

  final Goal goal;
  final Map<String, String> metricNames;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final number = NumberFormat.decimalPattern(l10n.localeName);

    String line(GoalProgress progress) {
      final name = metricNames[progress.metricId] ?? '';
      final target = number.format(progress.target);
      final current = progress.current;
      return current == null
          ? l10n.goalNoData(
              name,
              target,
              unitLabel(l10n, progress.unit, progress.target),
            )
          : l10n.goalProgress(
              name,
              number.format(current),
              target,
              unitLabel(l10n, progress.unit, progress.target),
            );
    }

    return ListTile(
      title: Text(goal.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(switch (goal.status) {
            GoalStatus.active => l10n.goalActive,
            GoalStatus.achieved => l10n.goalAchieved,
            GoalStatus.maintenance => l10n.goalMaintenance,
          }),
          // A half-way period would look like a setback in maintenance (AC-33).
          if (goal.status != GoalStatus.maintenance)
            for (final progress in goal.progress) Text(line(progress)),
        ],
      ),
    );
  }
}
