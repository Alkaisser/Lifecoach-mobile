import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../auth/api_action.dart';
import '../metrics/metrics.dart';
import 'goals.dart';

/// A free goal, or a quantified one when an active metric is chosen.
class NewGoalScreen extends ConsumerStatefulWidget {
  const NewGoalScreen({super.key});

  @override
  ConsumerState<NewGoalScreen> createState() => _NewGoalScreenState();
}

class _NewGoalScreenState extends ConsumerState<NewGoalScreen> with ApiAction {
  final _title = TextEditingController();
  final _target = TextEditingController();
  GoalKind _kind = GoalKind.oneOff;
  GoalPeriod _period = GoalPeriod.week;
  String? _metricId;

  @override
  void dispose() {
    _title.dispose();
    _target.dispose();
    super.dispose();
  }

  double? get _targetValue {
    final value = double.tryParse(_target.text.trim().replaceAll(',', '.'));
    return value != null && value >= 0 && value.isFinite ? value : null;
  }

  bool get _ready =>
      _title.text.trim().isNotEmpty &&
      (_metricId == null || _targetValue != null);

  Future<void> _create() => run(() async {
    final metricId = _metricId;
    await ref
        .read(apiClientProvider)
        .createGoal(
          title: _title.text.trim(),
          kind: _kind,
          target: metricId == null
              ? null
              : GoalTarget(
                  metricId: metricId,
                  value: _targetValue!,
                  period: _period,
                ),
        );
    if (!mounted) return;
    ref.invalidate(goalsProvider);
    context.pop();
  });

  ChoiceChip _chip(String label, bool selected, VoidCallback onSelected) =>
      ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(onSelected),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final metrics = ref.watch(metricsProvider(null)).value ?? const <Metric>[];
    final active = metrics.where((metric) => metric.active);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.newGoal)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: _title,
            maxLength: 120,
            decoration: InputDecoration(labelText: l10n.goalTitle),
            onChanged: (_) => setState(() {}),
          ),
          Wrap(
            spacing: 8,
            children: [
              _chip(
                l10n.goalOneOff,
                _kind == GoalKind.oneOff,
                () => _kind = GoalKind.oneOff,
              ),
              _chip(
                l10n.goalRecurring,
                _kind == GoalKind.recurring,
                () => _kind = GoalKind.recurring,
              ),
            ],
          ),
          if (active.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(l10n.goalMetric),
            Wrap(
              spacing: 8,
              children: [
                for (final metric in active)
                  _chip(
                    metric.name,
                    _metricId == metric.id,
                    () => _metricId = _metricId == metric.id ? null : metric.id,
                  ),
              ],
            ),
          ],
          if (_metricId != null) ...[
            TextField(
              controller: _target,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: l10n.goalTarget),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _chip(
                  l10n.perDay,
                  _period == GoalPeriod.day,
                  () => _period = GoalPeriod.day,
                ),
                _chip(
                  l10n.perWeek,
                  _period == GoalPeriod.week,
                  () => _period = GoalPeriod.week,
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          errorText(),
          FilledButton(
            onPressed: busy || !_ready ? null : _create,
            child: Text(l10n.createGoal),
          ),
        ],
      ),
    );
  }
}
