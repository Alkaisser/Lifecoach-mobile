import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../auth/api_action.dart';
import 'notifications.dart';

/// What Kairos told while the user was away. Opening one reads it.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen>
    with ApiAction {
  Future<void> _open(AppNotification notification) => run(() async {
    if (!notification.read) {
      await ref.read(apiClientProvider).readNotification(notification.id);
      if (!mounted) return;
      ref.invalidate(notificationsProvider);
    }
    if (notification.kind == 'insight') {
      context.pushReplacement('/why/${notification.refId}');
    } else {
      context.pop(); // the nudge is on Home
    }
  });

  Future<void> _readAll() => run(() async {
    await ref.read(apiClientProvider).readAllNotifications();
    if (mounted) ref.invalidate(notificationsProvider);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.notifications)),
      body: AsyncView(
        value: ref.watch(notificationsProvider),
        onRetry: () => ref.invalidate(notificationsProvider),
        builder: (data) => ListView(
          children: [
            errorText(),
            if (data.items.isEmpty) ListTile(title: Text(l10n.noNotifications)),
            if (data.unread > 0)
              TextButton(
                onPressed: busy ? null : _readAll,
                child: Text(l10n.markAllRead),
              ),
            for (final notification in data.items)
              ListTile(
                leading: Icon(
                  notification.read ? Icons.circle_outlined : Icons.circle,
                  size: 12,
                  semanticLabel: notification.read ? null : l10n.unread,
                ),
                title: Text(notification.text),
                onTap: () => _open(notification),
              ),
          ],
        ),
      ),
    );
  }
}
