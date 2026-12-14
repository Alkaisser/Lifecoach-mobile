import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import 'areas.dart';

/// The areas tab: the areas the user follows.
class AreasScreen extends ConsumerWidget {
  const AreasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabAreas)),
      body: AsyncView(
        value: ref.watch(areasProvider),
        onRetry: () => ref.invalidate(areasProvider),
        builder: (areas) {
          final followed = areas.where((area) => area.active).toList();
          // The list is useful without the trends, so their failure is silent.
          final trends = {
            for (final trend
                in ref.watch(areaTrendsProvider).value ?? <AreaTrend>[])
              trend.areaId: trend.trend,
          };
          final colors = Theme.of(context).colorScheme;
          final text = Theme.of(context).textTheme;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.areasIntro,
                      style: text.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Text(
                    l10n.activeAreas(followed.length),
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              for (final area in followed)
                _AreaCard(
                  area: area,
                  trend: trends[area.id],
                  onTap: () => context.push('/area/${area.id}'),
                ),
              if (followed.isEmpty)
                ListTile(
                  leading: const Icon(Icons.checklist),
                  title: Text(l10n.chooseAreas),
                  onTap: () => context.push('/onboarding/areas'),
                ),
              const SizedBox(height: 12),
              for (final (label, path) in [
                (l10n.addArea, '/onboarding/custom-area'),
                (l10n.weightsLink, '/weights'),
                (l10n.goals, '/goals'),
              ]) ...[
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  onPressed: () => context.push(path),
                  child: Text(label),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// An area of the hub: icon, name, how it goes in words, and what it aims at.
class _AreaCard extends StatelessWidget {
  const _AreaCard({
    required this.area,
    required this.trend,
    required this.onTap,
  });

  final Area area;
  final String? trend;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final sparse = trend == 'not_enough_data' || trend == 'no_data';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: colors.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: colors.outlineVariant),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.secondaryContainer,
                  foregroundColor: colors.primary,
                  child: Icon(areaIcon(area.icon)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        area.name,
                        style: text.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (area.aspiration case final aspiration?)
                        Text(
                          aspiration,
                          style: text.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (trend != null)
                  Chip(
                    label: Text(trendLabel(l10n, trend!)),
                    backgroundColor: sparse
                        ? colors.tertiaryContainer
                        : colors.secondaryContainer,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
