import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/unit_label.dart';
import '../areas/areas.dart';
import 'draft_card.dart';
import 'record_draft.dart';

/// A proposed record as one line: area, type and amount. Tapping it opens the
/// fields in place; only the caller decides which row is open.
class DraftRow extends StatelessWidget {
  const DraftRow({
    required this.draft,
    required this.areas,
    required this.index,
    required this.expanded,
    required this.onToggle,
    required this.onChanged,
    required this.onRemove,
    super.key,
  });

  final RecordDraft draft;
  final List<Area> areas;
  final int index;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  String _summary(AppLocalizations l10n, Area? area) {
    if (area == null) return l10n.chooseArea;
    final text = draft.value.text.trim();
    final amount = text.isEmpty
        ? l10n.noAmount
        : '$text ${unitLabel(l10n, draft.unit, double.tryParse(text.replaceAll(',', '.')))}';
    return '${area.name} · ${typeLabel(l10n, area.slug)} · $amount';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final area = areas.where((area) => area.id == draft.areaId).firstOrNull;
    return Card(
      margin: const EdgeInsets.only(top: 8),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            key: ValueKey('draft-$index'),
            onTap: onToggle,
            dense: true,
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: colors.primaryContainer,
              foregroundColor: colors.onPrimaryContainer,
              child: Icon(
                area == null ? Icons.help_outline : areaIcon(area.icon),
                size: 18,
              ),
            ),
            title: Text(
              _summary(l10n, area),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: IconButton(
              tooltip: l10n.remove,
              icon: const Icon(Icons.close),
              onPressed: onRemove,
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 150),
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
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
