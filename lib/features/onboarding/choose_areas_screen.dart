import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../areas/areas.dart';
import '../auth/api_action.dart';

/// The user picks the areas to follow. Nothing is saved until "Continue".
class ChooseAreasScreen extends ConsumerStatefulWidget {
  const ChooseAreasScreen({super.key});

  @override
  ConsumerState<ChooseAreasScreen> createState() => _ChooseAreasScreenState();
}

class _ChooseAreasScreenState extends ConsumerState<ChooseAreasScreen>
    with ApiAction {
  /// Area id to "follow", for the areas the user touched.
  final _choices = <String, bool>{};

  Future<void> _continue(List<Area> areas) => run(() async {
    final api = ref.read(apiClientProvider);
    for (final area in areas) {
      final follow = _choices[area.id] ?? area.active;
      if (follow != area.active) {
        await api.updateArea(area.id, active: follow);
      }
    }
    if (!mounted) return;
    ref.invalidate(areasProvider);
    // Not awaited: the button must work again after coming back.
    unawaited(context.push('/onboarding/depth'));
  });

  Widget _tile(AppLocalizations l10n, Area area, bool selected) => Semantics(
    selected: selected,
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => _choices[area.id] = !selected),
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Theme.of(context).colorScheme.surfaceContainer,
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outlineVariant,
            width: selected ? 2 : 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              area.name,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              selected ? l10n.areaChosen : l10n.areaTapToAdd,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.chooseAreasTitle),
        actions: [
          Text(
            l10n.stepOf(1, 2),
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          TextButton(
            onPressed: () => context.go('/home'),
            child: Text(l10n.skip),
          ),
        ],
      ),
      body: AsyncView(
        value: ref.watch(areasProvider),
        onRetry: () => ref.invalidate(areasProvider),
        builder: (areas) {
          final chosen = areas
              .where((area) => _choices[area.id] ?? area.active)
              .length;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // "Discover together" leads, on the accent colour.
              Material(
                color: colors.primary,
                borderRadius: BorderRadius.circular(18),
                child: ListTile(
                  minVerticalPadding: 12,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  textColor: colors.onPrimary,
                  iconColor: colors.onPrimary,
                  leading: const Icon(Icons.explore_outlined),
                  title: Text(
                    l10n.discoverTogether,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    l10n.discoverSubtitle,
                    style: TextStyle(color: colors.onPrimary),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/onboarding/discover'),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.chooseAreasHint,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final area in areas)
                    _tile(l10n, area, _choices[area.id] ?? area.active),
                ],
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 56),
                  alignment: Alignment.centerLeft,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () => context.push('/onboarding/custom-area'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.createOwnArea),
                    Text(
                      l10n.createOwnAreaExamples,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              errorText(),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: busy ? null : () => _continue(areas),
                child: Text(l10n.continueWithAreas(chosen)),
              ),
            ],
          );
        },
      ),
    );
  }
}
