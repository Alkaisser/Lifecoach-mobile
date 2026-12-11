import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'session.dart';

/// Warns a guest that an unused session ends and takes the data with it.
class GuestLinkCard extends ConsumerWidget {
  const GuestLinkCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (!(ref.watch(sessionProvider).value?.isGuest ?? false)) {
      return const SizedBox.shrink();
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.guestLinkWarning),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: () => context.push('/save-progress'),
              child: Text(l10n.guestLinkAction),
            ),
          ],
        ),
      ),
    );
  }
}
