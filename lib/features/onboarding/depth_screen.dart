import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';

/// Depth of the views and how far the coach goes. The API has no settings yet,
/// so both stay on the device.
class DepthScreen extends ConsumerStatefulWidget {
  const DepthScreen({super.key});

  @override
  ConsumerState<DepthScreen> createState() => _DepthScreenState();
}

class _DepthScreenState extends ConsumerState<DepthScreen> {
  String _depth = 'essential';
  String _intervention = 'inform';

  Future<void> _start() async {
    await ref
        .read(tokenStoreProvider)
        .writePreferences(depth: _depth, intervention: _intervention);
    if (mounted) context.go('/home');
  }

  Widget _choices(
    Map<String, String> labels,
    String selected,
    void Function(String value) onSelected,
  ) => Wrap(
    spacing: 8,
    children: [
      for (final MapEntry(key: value, value: label) in labels.entries)
        ChoiceChip(
          label: Text(label),
          selected: selected == value,
          onSelected: (_) => setState(() => onSelected(value)),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.depthTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(l10n.depthQuestion, style: title),
          const SizedBox(height: 8),
          _choices(
            {
              'essential': l10n.depthEssential,
              'functional': l10n.depthFunctional,
              'analytic': l10n.depthAnalytic,
            },
            _depth,
            (value) => _depth = value,
          ),
          const SizedBox(height: 24),
          Text(l10n.coachQuestion, style: title),
          const SizedBox(height: 8),
          _choices(
            {
              'inform': l10n.coachInform,
              'suggest': l10n.coachSuggest,
              'plan': l10n.coachPlan,
            },
            _intervention,
            (value) => _intervention = value,
          ),
          const SizedBox(height: 32),
          FilledButton(onPressed: _start, child: Text(l10n.start)),
        ],
      ),
    );
  }
}
