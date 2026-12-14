import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../app/theme.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../areas/areas.dart';
import '../auth/api_action.dart';
import '../auth/guest_link_card.dart';
import '../coach/why/why_link.dart';
import '../notifications/notifications.dart';
import '../notifications/notifications_button.dart';
import '../pet/pet_card.dart';
import 'home.dart';

/// One observation, one nudge and how each followed area goes, in words.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting(AppLocalizations l10n) => switch (DateTime.now().hour) {
    < 12 => l10n.goodMorning,
    < 19 => l10n.goodAfternoon,
    _ => l10n.goodEvening,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Loading Home can create a nudge or an insight, and their notification.
    ref.listen(homeProvider, (_, home) {
      if (home is AsyncData) ref.invalidate(notificationsProvider);
    });
    return Scaffold(
      appBar: AppBar(
        title: Text(_greeting(l10n)),
        actions: const [NotificationsButton()],
      ),
      body: AsyncView(
        value: ref.watch(homeProvider),
        onRetry: () => ref.invalidate(homeProvider),
        builder: (home) => RefreshIndicator(
          onRefresh: () => ref.refresh(homeProvider.future),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const GuestLinkCard(),
              const PetCard(),
              ...home.empty
                  ? [
                      Text(l10n.homeEmpty),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => context.push('/record'),
                        child: Text(l10n.addFirstRecord),
                      ),
                    ]
                  : [
                      if (home.observation case final observation?)
                        _ObservationCard(observation),
                      if (home.nudge case final nudge?)
                        _NudgeCard(nudge, key: ValueKey(nudge.id)),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.yourAreas,
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                              for (final area in home.areas)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(areaIcon(area.icon)),
                                  title: Text(area.name),
                                  trailing: Text(
                                    trendLabel(l10n, area.trend),
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                  onTap: () =>
                                      context.push('/area/${area.areaId}'),
                                ),
                            ],
                          ),
                        ),
                      ),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                        ),
                        onPressed: () => context.go('/areas'),
                        child: Text(l10n.seeAllAreas),
                      ),
                    ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ObservationCard extends StatelessWidget {
  const _ObservationCard(this.observation);

  final Observation observation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              observation.label == 'hypothesis'
                  ? l10n.labelHypothesis
                  : l10n.labelObservation,
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            Text(
              observation.text,
              style: Theme.of(context).extension<AppTokens>()!.kairosVoice,
            ),
            WhyLink(observation.insightId),
          ],
        ),
      ),
    );
  }
}

class _NudgeCard extends ConsumerStatefulWidget {
  const _NudgeCard(this.nudge, {super.key});

  final Nudge nudge;

  @override
  ConsumerState<_NudgeCard> createState() => _NudgeCardState();
}

class _NudgeCardState extends ConsumerState<_NudgeCard> with ApiAction {
  Future<void> _answer(Future<Nudge> Function(ApiClient api) answer) =>
      run(() async {
        await answer(ref.read(apiClientProvider));
        if (mounted) ref.invalidate(homeProvider);
      });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nudge = widget.nudge;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(nudge.text),
            Text(l10n.nudgeMinutes(nudge.minutes)),
            errorText(),
            if (nudge.status == 'done')
              Text(l10n.nudgeDone)
            else
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => _answer((api) => api.completeNudge(nudge.id)),
                    child: Text(l10n.done),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => _answer((api) => api.swapNudge(nudge.id)),
                    child: Text(l10n.nudgeDoesNotFit),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
