import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';

final goalsProvider = FutureProvider.autoDispose<List<Goal>>(
  (ref) => ref.watch(apiClientProvider).listGoals(),
  retry: noRetry,
);
