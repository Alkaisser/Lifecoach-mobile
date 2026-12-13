import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/unit_label.dart';
import 'record_draft.dart';

/// A [DraftFields] in a card, for a record that is edited on its own.
class DraftCard extends StatelessWidget {
  const DraftCard({
    required this.draft,
    required this.areas,
    required this.index,
    required this.onChanged,
    super.key,
  });

  final RecordDraft draft;
  final List<Area> areas;
  final int index;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: DraftFields(
        draft: draft,
        areas: areas,
        index: index,
        onChanged: onChanged,
        showType: true,
      ),
    ),
  );
}

/// Edits area, amount, unit and moment of a [RecordDraft].
class DraftFields extends StatelessWidget {
  const DraftFields({
    required this.draft,
    required this.areas,
    required this.index,
    required this.onChanged,
    this.showType = false,
    super.key,
  });

  final RecordDraft draft;
  final List<Area> areas;
  final int index;
  final VoidCallback onChanged;

  /// The type follows from the area; a summary row already says it.
  final bool showType;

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: area?.id,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.area),
          items: [
            for (final area in areas)
              DropdownMenuItem(value: area.id, child: Text(area.name)),
          ],
          onChanged: (id) {
            draft.areaId = id;
            onChanged();
          },
        ),
        if (showType && area != null)
          Text(l10n.recordType(typeLabel(l10n, area.slug))),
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
    );
  }
}
