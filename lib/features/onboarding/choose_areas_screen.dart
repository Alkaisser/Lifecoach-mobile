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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.chooseAreasTitle),
        actions: [
          TextButton(
            onPressed: () => context.go('/home'),
            child: Text(l10n.skip),
          ),
        ],
      ),
      body: AsyncView(
        value: ref.watch(areasProvider),
        onRetry: () => ref.invalidate(areasProvider),
        builder: (areas) => ListView(
          padding: const EdgeInsets.all(8),
          children: [
            ListTile(
              leading: const Icon(Icons.explore_outlined),
              title: Text(l10n.discoverTogether),
              onTap: () => context.push('/onboarding/discover'),
            ),
            for (final area in areas)
              CheckboxListTile(
                secondary: Icon(areaIcon(area.icon)),
                title: Text(area.name),
                value: _choices[area.id] ?? area.active,
                onChanged: (checked) =>
                    setState(() => _choices[area.id] = checked ?? false),
              ),
            ListTile(
              leading: const Icon(Icons.add),
              title: Text(l10n.createOwnArea),
              onTap: () => context.push('/onboarding/custom-area'),
            ),
            const SizedBox(height: 16),
            errorText(),
            FilledButton(
              onPressed: busy ? null : () => _continue(areas),
              child: Text(l10n.continueAction),
            ),
          ],
        ),
      ),
    );
  }
}
