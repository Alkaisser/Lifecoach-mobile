import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_exception.dart';
import 'models.dart';
import 'token_store.dart';

/// Calls the API. Every failure is an [ApiException]. Saving or deleting the
/// token of a session is up to the caller.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this._tokens,
    required this._http,
    this.deviceId,
    this.languageCode,
  });

  static const _timeout = Duration(seconds: 15);

  /// Includes the API prefix, for example `https://host/api/v1`.
  final Uri baseUrl;

  /// Installation id, used by the API to limit requests.
  final Future<String> Function()? deviceId;

  /// Called when the API rejects a guest whose period is over.
  void Function()? onGuestExpired;

  /// The API takes the language of new accounts from it.
  final String? languageCode;

  final TokenStore _tokens;
  final http.Client _http;

  Future<CodeChallenge> requestEmailCode(
    String email,
    Consents consents,
  ) async {
    return CodeChallenge.fromJson(
      await _post('/auth/email/code', {
        'email': email,
        'consents': consents.toJson(),
      }),
    );
  }

  Future<Session> verifyEmailCode({
    required String email,
    required String challengeId,
    required String code,
    required Consents consents,
  }) async {
    return Session.fromJson(
      await _post(
        '/auth/email/verify',
        _verification(email, challengeId, code, consents),
      ),
    );
  }

  Future<GuestSession> startGuest() async {
    return GuestSession.fromJson(await _post('/auth/guest'));
  }

  /// Turns the current guest into an account with a verified email.
  Future<void> saveGuestProgress({
    required String email,
    required String challengeId,
    required String code,
    required Consents consents,
  }) async {
    await _post(
      '/auth/guest/save-progress',
      _verification(email, challengeId, code, consents),
      true,
    );
  }

  Future<void> logout() async {
    await _post('/auth/logout', null, true);
  }

  Json _verification(
    String email,
    String challengeId,
    String code,
    Consents consents,
  ) => {
    'email': email,
    'challenge_id': challengeId,
    'code': code,
    'consents': consents.toJson(),
  };

  /// Returns the JSON body, empty for responses without one.
  Future<Json> _post(
    String path, [
    Json? body,
    bool authenticated = false,
  ]) async {
    final token = authenticated ? await _tokens.read() : null;
    final headers = {
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      'X-Device-Id': ?await deviceId?.call(),
      'Accept-Language': ?languageCode,
      if (token != null) 'Authorization': 'Bearer $token',
    };

    final http.Response response;
    try {
      response = await _http
          .post(
            baseUrl.replace(path: '${baseUrl.path}$path'),
            headers: headers,
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(_timeout);
    } on Exception {
      throw const ApiException(status: 0, code: 'network');
    }

    if (response.statusCode >= 300) {
      final problem = _problem(response);
      if (problem.code == 'guest_expired') onGuestExpired?.call();
      throw problem;
    }
    if (response.bodyBytes.isEmpty) return const {};
    return jsonDecode(utf8.decode(response.bodyBytes)) as Json;
  }

  ApiException _problem(http.Response response) {
    Object? body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      body = null; // not from the API, for example the page of a proxy
    }
    final seconds = int.tryParse(response.headers['retry-after'] ?? '');
    final retryAfter = seconds == null ? null : Duration(seconds: seconds);

    if (body case {
      'code': final String code,
      'message_key': final String key,
    }) {
      return ApiException(
        status: response.statusCode,
        code: code,
        messageKey: key,
        retryAfter: retryAfter,
      );
    }
    return ApiException(
      status: response.statusCode,
      code: 'unknown',
      retryAfter: retryAfter,
    );
  }
}
