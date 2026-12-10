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
    this.timeZone,
  });

  static const _timeout = Duration(seconds: 15);

  /// Includes the API prefix, for example `https://host/api/v1`.
  final Uri baseUrl;

  /// Installation id, used by the API to limit requests.
  final Future<String> Function()? deviceId;

  /// IANA time zone of the device, which defines what "today" is.
  final Future<String?> Function()? timeZone;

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

  Future<List<Area>> listAreas() async {
    final json = await _get('/areas');
    return _list(json['areas'], Area.fromJson);
  }

  Future<Area> createArea({
    required String name,
    required String icon,
    String? aspiration,
  }) async {
    return Area.fromJson(
      await _post('/areas', {
        'name': name,
        'icon': icon,
        'aspiration': ?aspiration,
      }, true),
    );
  }

  /// A [priorityRank] of 0 removes the priority.
  Future<Area> updateArea(String id, {bool? active, int? priorityRank}) async {
    return Area.fromJson(
      await _send(
        'PATCH',
        '/areas/$id',
        body: {'active': ?active, 'priority_rank': ?priorityRank},
        authenticated: true,
      ),
    );
  }

  Future<List<Metric>> listMetrics({String? areaId}) async {
    final json = await _get('/metrics/catalog', {'area_id': ?areaId});
    return _list(json['metrics'], Metric.fromJson);
  }

  Future<MetricDetail> getMetric(String id) async {
    return MetricDetail.fromJson(await _get('/metrics/$id'));
  }

  Future<Metric> activateMetric(String id, {required bool active}) async {
    return Metric.fromJson(
      await _post('/metrics/$id/activate', {'active': active}, true),
    );
  }

  Future<MetricSeries> metricProgress(String id, {int? days}) async {
    return MetricSeries.fromJson(
      await _get('/metrics/$id/progress', {
        ...await _today(),
        'days': ?days?.toString(),
      }),
    );
  }

  Future<List<AreaTrend>> areaTrends() async {
    final json = await _get('/progress/areas', await _today());
    return _list(json['areas'], AreaTrend.fromJson);
  }

  Future<List<Goal>> listGoals() async {
    final json = await _get('/goals', await _today());
    return _list(json['goals'], Goal.fromJson);
  }

  Future<Goal> createGoal({
    required String title,
    required GoalKind kind,
    GoalTarget? target,
  }) async {
    return Goal.fromJson(
      await _send(
        'POST',
        '/goals',
        query: await _today(),
        body: {
          'title': title,
          'kind': kind.wire,
          if (target != null) 'metrics': [target.toJson()],
        },
        authenticated: true,
      ),
    );
  }

  Future<Record> createRecord(NewRecord record) async {
    return Record.fromJson(
      await _post('/records', await _recordBody(record), true),
    );
  }

  Future<RecordHistory> getRecord(String id) async {
    return RecordHistory.fromJson(await _get('/records/$id'));
  }

  Future<Record> correctRecord(
    String id,
    NewRecord correction, {
    String? reason,
  }) async {
    return Record.fromJson(
      await _post('/records/$id/versions', {
        ...await _recordBody(correction),
        'change_reason': ?reason,
      }, true),
    );
  }

  Future<Map<String, String>> _today() async => {'tz': ?await timeZone?.call()};

  Future<Json> _recordBody(NewRecord record) async => {
    ...record.toJson(),
    'tz': await timeZone?.call() ?? 'UTC',
  };

  List<T> _list<T>(Object? items, T Function(Json json) fromJson) => [
    for (final item in items! as List<Object?>) fromJson(item! as Json),
  ];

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

  Future<Json> _get(String path, [Map<String, String>? query]) =>
      _send('GET', path, query: query, authenticated: true);

  Future<Json> _post(String path, [Json? body, bool authenticated = false]) =>
      _send('POST', path, body: body, authenticated: authenticated);

  /// Returns the JSON body, empty for responses without one.
  Future<Json> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Json? body,
    bool authenticated = false,
  }) async {
    final token = authenticated ? await _tokens.read() : null;
    final headers = {
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      'X-Device-Id': ?await deviceId?.call(),
      'Accept-Language': ?languageCode,
      if (token != null) 'Authorization': 'Bearer $token',
    };

    final request = http.Request(
      method,
      baseUrl.replace(
        path: '${baseUrl.path}$path',
        queryParameters: query == null || query.isEmpty ? null : query,
      ),
    )..headers.addAll(headers);
    if (body != null) request.bodyBytes = utf8.encode(jsonEncode(body));

    final http.Response response;
    try {
      response = await _http
          .send(request)
          .then(http.Response.fromStream)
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
