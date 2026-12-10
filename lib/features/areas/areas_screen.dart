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
          final followed = areas.where((area) => area.active);
          // The list is useful without the trends, so their failure is silent.
          final trends = {
            for (final trend
                in ref.watch(areaTrendsProvider).value ?? <AreaTrend>[])
              trend.areaId: trend.trend,
          };
          return ListView(
            children: [
              for (final area in followed)
                ListTile(
                  leading: Icon(areaIcon(area.icon)),
                  title: Text(area.name),
                  subtitle: switch (trends[area.id]) {
                    final trend? => Text(trendLabel(l10n, trend)),
                    null =>
                      area.aspiration == null ? null : Text(area.aspiration!),
                  },
                  onTap: () => context.push('/area/${area.id}'),
                ),
              if (followed.isEmpty)
                ListTile(
                  leading: const Icon(Icons.checklist),
                  title: Text(l10n.chooseAreas),
                  onTap: () => context.push('/onboarding/areas'),
                ),
              ListTile(
                leading: const Icon(Icons.add),
                title: Text(l10n.createOwnArea),
                onTap: () => context.push('/onboarding/custom-area'),
              ),
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(l10n.goals),
                onTap: () => context.push('/goals'),
              ),
            ],
          );
        },
      ),
    );
  }
}
