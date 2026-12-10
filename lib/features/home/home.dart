import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';

final homeProvider = FutureProvider.autoDispose<Home>(
  (ref) => ref.watch(apiClientProvider).home(),
  retry: noRetry,
);
