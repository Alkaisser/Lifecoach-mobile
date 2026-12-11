import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/unit_label.dart';
import 'record_draft.dart';

/// Edits area, amount, unit and moment of a [RecordDraft].
class DraftCard extends StatelessWidget {
  const DraftCard({
    required this.draft,
    required this.areas,
    required this.index,
    required this.onChanged,
    this.onRemove,
    super.key,
  });

  final RecordDraft draft;
  final List<Area> areas;
  final int index;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  Future<void> _pickWhen(BuildContext context) async {
    final current = draft.start?.toLocal() ?? DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(current.year - 1),
      lastDate: DateTime.now(),
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null) return;
    draft.start = DateTime(
      day.year,
      day.month,
      day.day,
      time.hour,
      time.minute,
    );
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final area = areas.where((area) => area.id == draft.areaId).firstOrNull;
    final units = unitsFor(area?.slug);
    if (!units.contains(draft.unit)) draft.unit = units.first;
    final start = draft.start?.toLocal();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: area?.id,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.area),
                    items: [
                      for (final area in areas)
                        DropdownMenuItem(
                          value: area.id,
                          child: Text(area.name),
                        ),
                    ],
                    onChanged: (id) {
                      draft.areaId = id;
                      onChanged();
                    },
                  ),
                ),
                if (onRemove != null)
                  IconButton(
                    tooltip: l10n.remove,
                    icon: const Icon(Icons.close),
                    onPressed: onRemove,
                  ),
              ],
            ),
            if (area != null) Text(l10n.recordType(typeLabel(l10n, area.slug))),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: ValueKey('value-$index'),
                    controller: draft.value,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.amount,
                      hintText: l10n.unknownValue,
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                    ),
                    onChanged: (_) => onChanged(),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: draft.unit,
                  hint: Text(l10n.unit),
                  items: [
                    for (final unit in units)
                      DropdownMenuItem(
                        value: unit,
                        child: Text(unitLabel(l10n, unit)),
                      ),
                  ],
                  onChanged: (unit) {
                    draft.unit = unit;
                    onChanged();
                  },
                ),
              ],
            ),
            TextButton.icon(
              onPressed: () => _pickWhen(context),
              icon: const Icon(Icons.schedule),
              label: Text(
                start == null
                    ? l10n.unknownWhen
                    : DateFormat.yMMMd(l10n.localeName).add_Hm().format(start),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
