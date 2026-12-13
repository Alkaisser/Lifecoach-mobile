import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';

final weightsProvider = FutureProvider.autoDispose<Weights>(
  (ref) => ref.watch(apiClientProvider).weights(),
  retry: noRetry,
);
