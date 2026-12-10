import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';

final notificationsProvider = FutureProvider.autoDispose<Notifications>(
  (ref) => ref.watch(apiClientProvider).listNotifications(),
  retry: noRetry,
);
