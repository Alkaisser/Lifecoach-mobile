import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../areas/areas.dart';
import '../home/home.dart';

/// Saved records change what Home and the areas show.
void refreshProgress(WidgetRef ref) {
  ref.invalidate(homeProvider);
  ref.invalidate(areaTrendsProvider);
  ref.invalidate(areaDetailProvider);
}
