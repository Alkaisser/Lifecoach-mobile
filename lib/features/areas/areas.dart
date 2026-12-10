import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';

final areasProvider = FutureProvider.autoDispose<List<Area>>(
  (ref) => ref.watch(apiClientProvider).listAreas(),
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
