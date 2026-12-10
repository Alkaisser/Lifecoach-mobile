import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../auth/session.dart';

/// The settings of the signed in user, null without a session.
final settingsProvider =
    AsyncNotifierProvider<SettingsController, UserSettings?>(
      SettingsController.new,
      retry: noRetry,
    );

class SettingsController extends AsyncNotifier<UserSettings?> {
  @override
  Future<UserSettings?> build() async {
    final signedIn = ref.watch(
      sessionProvider.select((session) => session.value != null),
    );
    if (!signedIn) return null;
    return _apply(await ref.watch(apiClientProvider).getSettings());
  }

  /// Saves only the given values.
  Future<void> change({
    String? theme,
    String? language,
    double? textScale,
    String? defaultDepth,
    Map<String, int>? coach,
  }) async {
    final saved = await ref
        .read(apiClientProvider)
        .updateSettings(
          theme: theme,
          language: language,
          textScale: textScale,
          defaultDepth: defaultDepth,
          coach: coach,
        );
    state = AsyncData(_apply(saved));
  }

  /// The API answers in the language of the app.
  UserSettings _apply(UserSettings settings) {
    ref.read(apiClientProvider).languageCode = settings.language;
    return settings;
  }
}
