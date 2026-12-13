import 'dart:convert';
import 'dart:typed_data';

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

  /// For uploads and answers that wait for a model.
  static const _slowTimeout = Duration(seconds: 60);

  /// Includes the API prefix, for example `https://host/api/v1`.
  final Uri baseUrl;

  /// Installation id, used by the API to limit requests.
  final Future<String> Function()? deviceId;

  /// IANA time zone of the device, which defines what "today" is.
  final Future<String?> Function()? timeZone;

  /// Called when the API rejects a guest whose period is over.
  void Function()? onGuestExpired;

  /// Called when the API no longer takes the token of the device.
  void Function()? onInvalidToken;

  /// The language of the answers. The API also takes the one of new accounts
  /// from it.
  String? languageCode;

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

  /// Signs the guest into the existing account of the email and adds what they recorded to it
  /// (AC-4). Returns the token of the account.
  Future<String> linkGuest({
    required String email,
    required String challengeId,
    required String code,
    required Consents consents,
  }) async {
    final json = await _post(
      '/auth/guest/link',
      _verification(email, challengeId, code, consents),
      true,
    );
    return json['token']! as String;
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

  Future<Pet> pet() async {
    return Pet.fromJson(
      await _send('GET', '/pet', query: await _today(), authenticated: true),
    );
  }

  Future<Weights> weights() async {
    return Weights.fromJson(
      await _send('GET', '/weights', authenticated: true),
    );
  }

  /// [mode] is `from_now`, `from_today` or `recalculate` (with [from], a past day as YYYY-MM-DD).
  Future<Weights> saveWeights(
    Map<String, int> weights, {
    required String mode,
    String? from,
  }) async {
    return Weights.fromJson(
      await _send(
        'PUT',
        '/weights',
        query: await _today(),
        body: {
          'mode': mode,
          'from': ?from,
          'weights': [
            for (final MapEntry(:key, :value) in weights.entries)
              {'area_id': key, 'weight': value},
          ],
        },
        authenticated: true,
      ),
    );
  }

  /// Everything stored about the user. Needs a recent sign in (403 `reauth_required`).
  Future<Json> exportData() =>
      _send('POST', '/privacy/export', authenticated: true);

  Future<Deletion> deletion() async => Deletion.fromJson(
    await _send('GET', '/privacy/deletion', authenticated: true),
  );

  Future<Deletion> requestDeletion() async => Deletion.fromJson(
    await _send('PUT', '/privacy/deletion', authenticated: true),
  );

  Future<void> cancelDeletion() async {
    await _send('DELETE', '/privacy/deletion', authenticated: true);
  }

  Future<List<OverallDay>> overallProgress({int days = 30}) async {
    final json = await _send(
      'GET',
      '/progress/overall',
      query: {...await _today(), 'days': '$days'},
      authenticated: true,
    );
    return _list(json['days'], OverallDay.fromJson);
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

  Future<Record> createRecord(NewRecord record) async =>
      sendRecord(await prepareRecord(record));

  /// The body of a creation, with the time zone of now: what an offline save keeps for later.
  Future<Json> prepareRecord(NewRecord record) => _recordBody(record);

  /// Sends a body from [prepareRecord]. The same `client_record_id` never creates two records.
  Future<Record> sendRecord(Json body) async =>
      Record.fromJson(await _post('/records', body, true));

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

  /// Proposes the records said in [text]. Saves nothing.
  Future<Interpretation> interpret(String text) async {
    return Interpretation.fromJson(
      await _send(
        'POST',
        '/records/interpret',
        body: {'text': text, 'tz': await _zone()},
        authenticated: true,
        slow: true,
      ),
    );
  }

  /// [audio] is an non-fragmented m4a of at most 60 s and 1 MB.
  Future<Transcript> transcribe(Uint8List audio) async {
    return Transcript.fromJson(
      await _send(
        'POST',
        '/voice/transcribe',
        audio: audio,
        authenticated: true,
        slow: true,
      ),
    );
  }

  Future<AreaDetail> areaDetail(
    String id, {
    DetailLevel level = DetailLevel.essential,
  }) async {
    return AreaDetail.fromJson(
      await _get('/areas/$id/detail', {...await _today(), 'level': level.name}),
    );
  }

  Future<Home> home() async {
    return Home.fromJson(
      await _send(
        'GET',
        '/home',
        query: await _today(),
        authenticated: true,
        slow: true,
      ),
    );
  }

  Future<Nudge> completeNudge(String id) async {
    return Nudge.fromJson(await _post('/nudges/$id/done', null, true));
  }

  /// Returns a smaller nudge that replaces this one.
  Future<Nudge> swapNudge(String id) async {
    return Nudge.fromJson(
      await _send('POST', '/nudges/$id/swap', authenticated: true, slow: true),
    );
  }

  Future<List<CoachMessage>> coachMessages() async {
    final json = await _get('/coach/messages');
    return _list(json['messages'], CoachMessage.fromJson);
  }

  Future<CoachExchange> sendCoachMessage(
    String text, {
    String channel = 'text',
    String? sttEngine,
  }) async {
    return CoachExchange.fromJson(
      await _send(
        'POST',
        '/coach/messages',
        body: {
          'text': text,
          'channel': channel,
          'stt_engine': ?sttEngine,
          'tz': await _zone(),
        },
        authenticated: true,
        slow: true,
      ),
    );
  }

  Future<Explanation> explainInsight(String id) async {
    return Explanation.fromJson(await _get('/insights/$id/explanation'));
  }

  Future<Proposal> answerProposal(String id, {required bool accept}) async {
    return Proposal.fromJson(
      await _send(
        'POST',
        '/proposals/$id/${accept ? 'accept' : 'reject'}',
        query: await _today(),
        authenticated: true,
      ),
    );
  }

  Future<UserSettings> getSettings() async {
    return UserSettings.fromJson(await _get('/me/settings'));
  }

  /// Only the given values change.
  Future<UserSettings> updateSettings({
    String? theme,
    String? language,
    double? textScale,
    String? defaultDepth,
    Map<String, int>? coach,
  }) async {
    return UserSettings.fromJson(
      await _send(
        'PATCH',
        '/me/settings',
        body: {
          'theme': ?theme,
          'language': ?language,
          'text_scale': ?textScale,
          'default_depth': ?defaultDepth,
          'coach': ?coach,
        },
        authenticated: true,
      ),
    );
  }

  Future<Notifications> listNotifications() async {
    return Notifications.fromJson(await _get('/notifications'));
  }

  Future<void> readNotification(String id) async {
    await _post('/notifications/$id/read', null, true);
  }

  Future<void> readAllNotifications() async {
    await _post('/notifications/read-all', null, true);
  }

  Future<String> _zone() async => await timeZone?.call() ?? 'UTC';

  Future<Map<String, String>> _today() async => {'tz': ?await timeZone?.call()};

  Future<Json> _recordBody(NewRecord record) async => {
    ...record.toJson(),
    'tz': await _zone(),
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
    Uint8List? audio,
    bool authenticated = false,
    bool slow = false,
  }) async {
    final token = authenticated ? await _tokens.read() : null;
    final headers = {
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (audio != null) 'Content-Type': 'audio/mp4',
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
    if (audio != null) request.bodyBytes = audio;

    final http.Response response;
    try {
      response = await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(slow ? _slowTimeout : _timeout);
    } on Exception {
      throw const ApiException(status: 0, code: 'network');
    }

    if (response.statusCode >= 300) {
      final problem = _problem(response);
      if (problem.code == 'guest_expired') onGuestExpired?.call();
      // A late answer to an older token must not end a newer session.
      if (problem.code == 'invalid_token' &&
          token != null &&
          token == await _tokens.read()) {
        onInvalidToken?.call();
      }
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
