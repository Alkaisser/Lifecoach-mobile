import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../app/choices.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../auth/api_action.dart';
import 'weights.dart';

/// AC-34 and AC-35: sliders from 1 to 10 with the normalized share of each area, and when the
/// new weights start to count. Saving creates a version: the records and the past never change.
class WeightsScreen extends ConsumerStatefulWidget {
  const WeightsScreen({super.key});

  @override
  ConsumerState<WeightsScreen> createState() => _WeightsScreenState();
}

class _WeightsScreenState extends ConsumerState<WeightsScreen> with ApiAction {
  Map<String, int>? _draft;
  String _mode = 'from_today';
  DateTime? _from;

  /// Nothing to save until a weight moves.
  bool _changed(Weights data) =>
      data.weights.any((w) => _draft?[w.areaId] != w.weight);

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _from ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );
    if (picked != null) setState(() => _from = picked);
  }

  Future<void> _save() => run(() async {
    final from = _mode == 'recalculate' && _from != null
        ? DateFormat('yyyy-MM-dd').format(_from!)
        : null;
    await ref
        .read(apiClientProvider)
        .saveWeights(_draft!, mode: _mode, from: from);
    ref.invalidate(weightsProvider);
    if (mounted) context.pop();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.weightsTitle)),
      body: AsyncView(
        value: ref.watch(weightsProvider),
        onRetry: () => ref.invalidate(weightsProvider),
        builder: (data) {
          final draft = _draft ??= {
            for (final w in data.weights) w.areaId: w.weight,
          };
          final total = draft.values.fold<int>(0, (a, b) => a + b);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l10n.weightsIntro),
              for (final area in data.weights) ...[
                const SizedBox(height: 12),
                Text(
                  '${area.name} · ${l10n.weightShare(draft[area.areaId]!, (100 * draft[area.areaId]! / total).round())}',
                ),
                Slider(
                  key: ValueKey('weight-${area.areaId}'),
                  min: 1,
                  max: 10,
                  divisions: 9,
                  label: '${draft[area.areaId]}',
                  value: draft[area.areaId]!.toDouble(),
                  onChanged: (v) =>
                      setState(() => draft[area.areaId] = v.round()),
                ),
              ],
              const SizedBox(height: 16),
              Text(l10n.weightsWhen),
              Choices(
                key: const ValueKey('weights-mode'),
                labels: {
                  'from_now': l10n.weightsFromNow,
                  'from_today': l10n.weightsFromToday,
                  'recalculate': l10n.weightsRecalculate,
                },
                selected: _mode,
                onSelected: (mode) => setState(() => _mode = mode),
              ),
              if (_mode == 'recalculate') ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _pickDate,
                  child: Text(
                    _from == null
                        ? l10n.weightsPickDate
                        : DateFormat.yMMMd().format(_from!),
                  ),
                ),
                Text(l10n.weightsRecalculateNote),
              ],
              errorText(),
              const SizedBox(height: 16),
              FilledButton(
                onPressed:
                    busy ||
                        !_changed(data) ||
                        (_mode == 'recalculate' && _from == null)
                    ? null
                    : _save,
                child: Text(l10n.saveChanges),
              ),
            ],
          );
        },
      ),
    );
  }
}
