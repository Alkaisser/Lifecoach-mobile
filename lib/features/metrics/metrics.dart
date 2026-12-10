import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';

/// The catalog of an area, or the whole one with a null area id.
final metricsProvider = FutureProvider.autoDispose
    .family<List<Metric>, String?>(
      (ref, areaId) => ref.watch(apiClientProvider).listMetrics(areaId: areaId),
      retry: noRetry,
    );
