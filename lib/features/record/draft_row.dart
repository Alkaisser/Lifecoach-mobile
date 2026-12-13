import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/unit_label.dart';
import 'draft_card.dart';
import 'record_draft.dart';

/// A proposed record as a row of the proposal: area and type, amount, and a
/// line about when. While [editing] its fields open in place so that area,
/// amount and time can be corrected before anything is saved.
class DraftRow extends StatelessWidget {
  const DraftRow({
    required this.draft,
    required this.areas,
    required this.index,
    required this.editing,
    required this.onChanged,
    required this.onRemove,
    super.key,
  });

  final RecordDraft draft;
  final List<Area> areas;
  final int index;
  final bool editing;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  String _title(AppLocalizations l10n, Area? area) => area == null
      ? l10n.chooseArea
      : '${area.name} · ${typeLabel(l10n, area.slug).toLowerCase()}';

  String? _amount(AppLocalizations l10n) {
    final text = draft.value.text.trim();
    if (text.isEmpty) return null;
    final number = double.tryParse(text.replaceAll(',', '.'));
    return '$text ${unitLabel(l10n, draft.unit, number)}';
  }

  String _day(AppLocalizations l10n) {
    final start = draft.start?.toLocal();
    if (start == null) return l10n.unknownWhen;
    final now = DateTime.now();
    final today =
        start.year == now.year &&
        start.month == now.month &&
        start.day == now.day;
    return today
        ? l10n.dayToday
        : DateFormat.MMMd(l10n.localeName).format(start);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final mute = Theme.of(context).colorScheme.onSurfaceVariant;
    final area = areas.where((area) => area.id == draft.areaId).firstOrNull;
    final amount = _amount(l10n);
    final day = _day(l10n);
    final open = editing || !draft.isValid;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            key: ValueKey('draft-$index'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_title(l10n, area), style: text.bodyMedium),
                    Text(
                      amount == null
                          ? l10n.draftHintNoAmount(day)
                          : l10n.draftHintEditable(day),
                      style: text.bodySmall?.copyWith(color: mute),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                amount ?? l10n.noAmount,
                style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              if (open)
                IconButton(
                  tooltip: l10n.remove,
                  icon: const Icon(Icons.close),
                  onPressed: onRemove,
                ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 150),
            alignment: Alignment.topCenter,
            child: open
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: DraftFields(
                      draft: draft,
                      areas: areas,
                      index: index,
                      onChanged: onChanged,
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
