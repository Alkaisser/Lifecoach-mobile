import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the opaque session token (ADR-006) and the end of the guest period in
/// the secure storage of the device.
class TokenStore {
  TokenStore([this._storage = const FlutterSecureStorage()]);

  static const _key = 'session_token';
  static const _guestKey = 'guest_expires_at';

  final FlutterSecureStorage _storage;

  Future<String?> read() => _storage.read(key: _key);

  /// Null for accounts, which are not guests.
  Future<DateTime?> readGuestExpiry() async {
    final value = await _storage.read(key: _guestKey);
    return value == null ? null : DateTime.tryParse(value);
  }

  Future<void> write(String token, {DateTime? guestExpiresAt}) async {
    await _storage.write(key: _key, value: token);
    await _storage.write(
      key: _guestKey,
      value: guestExpiresAt?.toIso8601String(),
    );
  }

  Future<void> delete() async {
    await _storage.delete(key: _key);
    await _storage.delete(key: _guestKey);
  }
}
