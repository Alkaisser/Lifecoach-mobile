import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../app/choices.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../areas/areas.dart';
import '../auth/account_section.dart';
import '../auth/api_action.dart';
import '../record/progress_refresh.dart';
import 'settings.dart';

/// Account, appearance, depth, the coach controls and the priority areas.
/// Each choice is saved on its own.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> with ApiAction {
  SettingsController get _settings => ref.read(settingsProvider.notifier);

  Future<void> _changeLanguage(String language) => run(() async {
    await _settings.change(language: language);
    if (!mounted) return;
    ref.invalidate(areasProvider);
    refreshProgress(ref);
  });

  Future<void> _rank(Area area, int rank) => run(() async {
    await ref.read(apiClientProvider).updateArea(area.id, priorityRank: rank);
    if (!mounted) return;
    ref.invalidate(areasProvider);
    refreshProgress(ref);
  });

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );

  List<Widget> _appearance(AppLocalizations l10n, UserSettings settings) => [
    _heading(l10n.theme),
    Choices(
      key: const ValueKey('theme'),
      labels: {
        'system': l10n.themeSystem,
        'light': l10n.themeLight,
        'dark': l10n.themeDark,
      },
      selected: settings.theme,
      onSelected: (theme) => run(() => _settings.change(theme: theme)),
    ),
    _heading(l10n.language),
    Choices(
      key: const ValueKey('language'),
      // Each language in its own words.
      labels: const {'es': 'Español', 'en': 'English'},
      selected: settings.language,
      onSelected: _changeLanguage,
    ),
    _heading(l10n.textSize),
    Choices(
      key: const ValueKey('textScale'),
      labels: {0.8: '80%', 1.0: '100%', 1.3: '130%', 1.6: '160%', 2.0: '200%'},
      selected: settings.textScale,
      onSelected: (scale) => run(() => _settings.change(textScale: scale)),
    ),
    _heading(l10n.depthQuestion),
    Choices(
      key: const ValueKey('depth'),
      labels: {
        'essential': l10n.depthEssential,
        'functional': l10n.depthFunctional,
      },
      selected: settings.defaultDepth,
      onSelected: (depth) => run(() => _settings.change(defaultDepth: depth)),
    ),
  ];

  List<Widget> _coach(AppLocalizations l10n, UserSettings settings) => [
    _heading(l10n.coachControls),
    Text(l10n.coachControlsScale),
    for (final (control, label) in [
      ('inference', l10n.coachInference),
      ('intervention', l10n.coachIntervention),
      ('autonomy', l10n.coachAutonomy),
      ('tolerance', l10n.coachTolerance),
    ]) ...[
      const SizedBox(height: 8),
      Text(label),
      Choices(
        key: ValueKey(control),
        labels: const {0: '0', 1: '1', 2: '2', 3: '3'},
        selected: settings.coach[control],
        onSelected: (level) =>
            run(() => _settings.change(coach: {control: level!})),
      ),
    ],
  ];

  List<Widget> _priorities(AppLocalizations l10n) {
    final areas = ref.watch(areasProvider).value ?? const <Area>[];
    return [
      ListTile(
        key: const ValueKey('weights-link'),
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.weightsLink),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/weights'),
      ),
      ListTile(
        key: const ValueKey('privacy-link'),
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.privacyTitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/privacy'),
      ),
      _heading(l10n.priorityAreas),
      for (final area in areas.where((area) => area.active)) ...[
        const SizedBox(height: 8),
        Text(area.name),
        Choices(
          key: ValueKey('priority-${area.id}'),
          labels: {0: l10n.noPriority, 1: '1', 2: '2', 3: '3', 4: '4'},
          selected: area.priorityRank ?? 0,
          onSelected: (rank) => _rank(area, rank),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabProfile)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AccountSection(),
            errorText(),
            AsyncView(
              value: ref.watch(settingsProvider),
              onRetry: () => ref.invalidate(settingsProvider),
              builder: (settings) => settings == null
                  ? const SizedBox.shrink()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ..._appearance(l10n, settings),
                        ..._coach(l10n, settings),
                        ..._priorities(l10n),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
