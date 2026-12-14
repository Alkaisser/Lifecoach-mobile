import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/choices.dart';
import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../auth/api_action.dart';
import '../profile/settings.dart';

/// Default depth of the views and how far the coach goes.
class DepthScreen extends ConsumerStatefulWidget {
  const DepthScreen({super.key});

  @override
  ConsumerState<DepthScreen> createState() => _DepthScreenState();
}

class _DepthScreenState extends ConsumerState<DepthScreen> with ApiAction {
  String _depth = 'essential';

  /// The level of the intervention control; 0 would switch nudges off.
  int _intervention = 1;

  /// 1.0 follows the device; only a different choice is sent.
  double _textScale = 1.0;

  Future<void> _start() => run(() async {
    await ref
        .read(settingsProvider.notifier)
        .change(
          defaultDepth: _depth,
          coach: {'intervention': _intervention},
          textScale: _textScale == 1.0 ? null : _textScale,
        );
    if (mounted) context.go('/home');
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.depthTitle),
        actions: [
          Text(l10n.stepOf(2, 2)),
          TextButton(
            onPressed: () => context.go('/home'),
            child: Text(l10n.skip),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(l10n.depthQuestion, style: title),
          const SizedBox(height: 8),
          Choices(
            labels: {
              'essential': l10n.depthEssential,
              'functional': l10n.depthFunctional,
            },
            selected: _depth,
            onSelected: (value) => setState(() => _depth = value),
          ),
          const SizedBox(height: 24),
          Text(l10n.coachQuestion, style: title),
          const SizedBox(height: 8),
          Choices(
            labels: {
              1: l10n.coachInform,
              2: l10n.coachSuggest,
              3: l10n.coachPlan,
            },
            selected: _intervention,
            onSelected: (value) => setState(() => _intervention = value),
          ),
          const SizedBox(height: 24),
          Text(l10n.textSize, style: title),
          const SizedBox(height: 8),
          Choices(
            labels: {
              0.8: l10n.textSizeSmall,
              1.0: l10n.textSizeSystem,
              1.3: l10n.textSizeLarge,
            },
            selected: _textScale,
            onSelected: (value) => setState(() => _textScale = value),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.labelProposal,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.depthStartSimple,
                    style: Theme.of(context)
                        .extension<AppTokens>()!
                        .kairosVoice,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          errorText(),
          FilledButton(
            onPressed: busy ? null : _start,
            child: Text(l10n.start),
          ),
        ],
      ),
    );
  }
}
