import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';

final areasProvider = FutureProvider.autoDispose<List<Area>>(
  (ref) => ref.watch(apiClientProvider).listAreas(),
  retry: noRetry,
);

final areaTrendsProvider = FutureProvider.autoDispose<List<AreaTrend>>(
  (ref) => ref.watch(apiClientProvider).areaTrends(),
  retry: noRetry,
);

final areaDetailProvider = FutureProvider.autoDispose
    .family<AreaDetail, (String, DetailLevel)>(
      (ref, key) =>
          ref.watch(apiClientProvider).areaDetail(key.$1, level: key.$2),
      retry: noRetry,
    );

IconData areaIcon(String icon) => switch (icon) {
  'nutrition' => Icons.restaurant,
  'exercise' => Icons.fitness_center,
  'sleep' => Icons.bedtime_outlined,
  'studies' => Icons.school_outlined,
  'heart' => Icons.favorite_outline,
  'work' => Icons.work_outline,
  'money' => Icons.savings_outlined,
  'music' => Icons.music_note,
  _ => Icons.star_outline,
};

/// How an area goes, in words and without percentages.
String trendLabel(AppLocalizations l10n, String trend) => switch (trend) {
  'up' => l10n.trendUp,
  'stable' => l10n.trendStable,
  'down' => l10n.trendDown,
  'not_enough_data' => l10n.trendNotEnoughData,
  _ => l10n.trendNoData,
};
