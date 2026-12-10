import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api.dart';

/// The signed in user, a guest or an account. The token stays in [TokenStore].
class UserSession {
  const UserSession({this.guestExpiresAt});

  final DateTime? guestExpiresAt;

  bool get isGuest => guestExpiresAt != null;
}

/// Null when there is no session.
final sessionProvider = AsyncNotifierProvider<SessionController, UserSession?>(
  SessionController.new,
);

class SessionController extends AsyncNotifier<UserSession?> {
  TokenStore get _tokens => ref.read(tokenStoreProvider);

  @override
  Future<UserSession?> build() async {
    try {
      if (await _tokens.read() == null) return null;
      return UserSession(guestExpiresAt: await _tokens.readGuestExpiry());
    } on PlatformException {
      return null; // unreadable secure storage: sign in again
    }
  }

  Future<void> start(String token, {DateTime? guestExpiresAt}) async {
    await _tokens.write(token, guestExpiresAt: guestExpiresAt);
    state = AsyncData(UserSession(guestExpiresAt: guestExpiresAt));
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
