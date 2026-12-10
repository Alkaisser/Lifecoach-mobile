import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api.dart';

/// The signed in user, a guest or an account. The token stays in [TokenStore].
class UserSession {
  const UserSession({this.guestExpiresAt, this.isNew = false});

  final DateTime? guestExpiresAt;

  /// Just created: the app goes to onboarding.
  final bool isNew;

  bool get isGuest => guestExpiresAt != null;

  /// The guest has to save their progress to go on.
  bool get guestExpired => guestExpiresAt?.isAfter(DateTime.now()) == false;

  /// Days of the guest period that are left, counting the current one.
  int get guestDaysLeft {
    final left = guestExpiresAt?.difference(DateTime.now()) ?? Duration.zero;
    return (left.inSeconds / Duration.secondsPerDay).ceil();
  }
}

/// Null when there is no session.
final sessionProvider = AsyncNotifierProvider<SessionController, UserSession?>(
  SessionController.new,
);

class SessionController extends AsyncNotifier<UserSession?> {
  TokenStore get _tokens => ref.read(tokenStoreProvider);

  @override
  Future<UserSession?> build() async {
    ref.watch(apiClientProvider)
      ..onGuestExpired = _expireGuest
      ..onInvalidToken = end;
    try {
      if (await _tokens.read() == null) return null;
      return UserSession(guestExpiresAt: await _tokens.readGuestExpiry());
    } on PlatformException {
      return null; // unreadable secure storage: sign in again
    }
  }

  Future<void> start(
    String token, {
    DateTime? guestExpiresAt,
    bool isNew = false,
  }) async {
    await _tokens.write(token, guestExpiresAt: guestExpiresAt);
    state = AsyncData(
      UserSession(guestExpiresAt: guestExpiresAt, isNew: isNew),
    );
  }

  /// The guest saved their progress: same token, now of an account.
  Future<void> keepAccount() async {
    await _tokens.writeGuestExpiry(null);
    state = const AsyncData(UserSession());
  }

  Future<void> _expireGuest() async {
    if (!(state.value?.isGuest ?? false)) return;
    final now = DateTime.now();
    await _tokens.writeGuestExpiry(now);
    state = AsyncData(UserSession(guestExpiresAt: now));
  }

  /// Signs out of the device even when the API cannot be told.
  Future<void> logout() async {
    try {
      await ref.read(apiClientProvider).logout();
    } on ApiException {
      // The token is forgotten anyway; the session expires on the server.
    }
    await end();
  }

  Future<void> end() async {
    await _tokens.delete();
    state = const AsyncData(null);
  }
}
