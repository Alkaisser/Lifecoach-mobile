import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the opaque session token (ADR-006), the end of the guest period and the
/// installation id in the secure storage of the device.
class TokenStore {
  TokenStore([this._storage = const FlutterSecureStorage()]);

  static const _key = 'session_token';
  static const _guestKey = 'guest_expires_at';
  static const _deviceKey = 'device_id';

  final FlutterSecureStorage _storage;
  Future<String>? _deviceId;

  /// Random id of the installation, created once. Signing out keeps it.
  Future<String> deviceId() => _deviceId ??= _loadDeviceId();

  Future<String> _loadDeviceId() async {
    final stored = await _storage.read(key: _deviceKey);
    if (stored != null) return stored;
    final random = Random.secure();
    final id = [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    await _storage.write(key: _deviceKey, value: id);
    return id;
  }

  Future<String?> read() => _storage.read(key: _key);

  /// Null for accounts, which are not guests.
  Future<DateTime?> readGuestExpiry() async {
    final value = await _storage.read(key: _guestKey);
    return value == null ? null : DateTime.tryParse(value);
  }

  /// Null turns the session into the one of an account.
  Future<void> writeGuestExpiry(DateTime? expiresAt) =>
      _storage.write(key: _guestKey, value: expiresAt?.toIso8601String());

  Future<void> write(String token, {DateTime? guestExpiresAt}) async {
    await _storage.write(key: _key, value: token);
    await writeGuestExpiry(guestExpiresAt);
  }

  /// Onboarding choices, kept here until the API has settings for them.
  Future<void> writePreferences({
    required String depth,
    required String intervention,
  }) async {
    await _storage.write(key: 'depth', value: depth);
    await _storage.write(key: 'coach_intervention', value: intervention);
  }

  Future<bool> readDeviceStt() async =>
      await _storage.read(key: 'device_stt') == 'true';

  Future<void> writeDeviceStt(bool enabled) =>
      _storage.write(key: 'device_stt', value: '$enabled');

  Future<void> delete() async {
    await _storage.delete(key: _key);
    await _storage.delete(key: _guestKey);
  }
}
