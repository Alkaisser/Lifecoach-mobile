import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';

final petProvider = FutureProvider.autoDispose<Pet>(
  (ref) => ref.watch(apiClientProvider).pet(),
  retry: noRetry,
);
