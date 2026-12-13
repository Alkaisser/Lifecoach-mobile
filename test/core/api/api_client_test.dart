import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lifecoach/core/api/api.dart';

const _consents = Consents(terms: true, privacy: true);

void main() {
  late List<http.Request> requests;
  late TokenStore tokens;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    requests = [];
    tokens = TokenStore();
  });

  ApiClient client(int status, [Object? body, Map<String, String>? headers]) {
    return ApiClient(
      baseUrl: Uri.parse('https://api.test/api/v1'),
      tokens: tokens,
      deviceId: () async => 'device-1',
      languageCode: 'en',
      http: MockClient((request) async {
        requests.add(request);
        final text = body is String ? body : jsonEncode(body);
        return http.Response(
          body == null ? '' : text,
          status,
          headers: headers ?? {},
        );
      }),
    );
  }

  test('requestEmailCode posts the consents and reads the challenge', () async {
    final challenge = await client(202, {
      r'$schema': 'https://api.test/schema.json',
      'challenge_id': 'abc',
      'code_length': 6,
      'resend_after_seconds': 60,
      'expires_in_seconds': 600,
    }).requestEmailCode('ana@example.com', _consents);

    expect(challenge.challengeId, 'abc');
    expect(challenge.codeLength, 6);
    expect(challenge.resendAfter, const Duration(seconds: 60));
    expect(challenge.expiresIn, const Duration(minutes: 10));
    final request = requests.single;
    expect(request.url.toString(), 'https://api.test/api/v1/auth/email/code');
    expect(request.headers['X-Device-Id'], 'device-1');
    expect(request.headers['Accept-Language'], 'en');
    expect(jsonDecode(request.body), {
      'email': 'ana@example.com',
      'consents': {'terms': true, 'privacy': true, 'news': false},
    });
  });

  test('sign in and guest read their sessions without a token', () async {
    await tokens.write('old');
    final login =
        await client(200, {
          'token': 't1',
          'is_guest': false,
          'created': true,
        }).verifyEmailCode(
          email: 'ana@example.com',
          challengeId: 'abc',
          code: '123456',
          consents: _consents,
        );
    final guest = await client(201, {
      'token': 't2',
      'is_guest': true,
      'guest_expires_at': '2026-12-24T10:00:00Z',
    }).startGuest();

    expect((login.token, login.created), ('t1', true));
    expect(guest.token, 't2');
    expect(guest.expiresAt, DateTime.utc(2026, 12, 24, 10));
    expect(requests.map((r) => r.headers['Authorization']), [null, null]);
  });

  test('session operations send the stored bearer token', () async {
    await tokens.write('secret');
    await client(204).logout();
    await client(200, {'is_guest': false}).saveGuestProgress(
      email: 'ana@example.com',
      challengeId: 'abc',
      code: '123456',
      consents: _consents,
    );

    expect(requests.map((r) => r.headers['Authorization']), [
      'Bearer secret',
      'Bearer secret',
    ]);
  });

  test('a problem+json response becomes an ApiException', () async {
    final call = client(
      429,
      {'status': 429, 'code': 'rate_limited', 'message_key': 'errors.x'},
      {'retry-after': '30'},
    ).startGuest();

    await expectLater(
      call,
      throwsA(
        isA<ApiException>()
            .having((e) => e.status, 'status', 429)
            .having((e) => e.code, 'code', 'rate_limited')
            .having((e) => e.messageKey, 'messageKey', 'errors.x')
            .having(
              (e) => e.retryAfter,
              'retryAfter',
              const Duration(seconds: 30),
            ),
      ),
    );
  });

  test('an error that is not a problem is unknown', () async {
    await expectLater(
      client(502, '<html>').startGuest(),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'unknown')),
    );
  });

  test('transcribe sends the audio as the raw body', () async {
    final transcript = await client(200, {
      'transcript': 'I studied',
      'language': 'en',
      'stt_engine': 'local_whisper',
      'duration_seconds': 3,
    }).transcribe(Uint8List.fromList([1, 2, 3]));

    expect(transcript.text, 'I studied');
    expect(transcript.sttEngine, 'local_whisper');
    final request = requests.single;
    expect(request.headers['Content-Type'], 'audio/mp4');
    expect(request.bodyBytes, [1, 2, 3]);
  });

  test('a connection failure becomes an ApiException', () async {
    final offline = ApiClient(
      baseUrl: Uri.parse('https://api.test/api/v1'),
      tokens: tokens,
      http: MockClient((_) => throw http.ClientException('offline')),
    );

    await expectLater(
      offline.startGuest(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.messageKey,
          'messageKey',
          'errors.network',
        ),
      ),
    );
  });

  test('the token store keeps and forgets the token', () async {
    await tokens.write('secret');
    expect(await tokens.read(), 'secret');
    await tokens.delete();
    expect(await tokens.read(), isNull);
  });

  test('the base URL can be injected through its provider', () {
    final container = ProviderContainer(
      overrides: [
        apiBaseUrlProvider.overrideWithValue(Uri.parse('https://x.test/v1')),
      ],
    );
    addTearDown(container.dispose);

    expect(
      container.read(apiClientProvider).baseUrl.toString(),
      'https://x.test/v1',
    );
  });

  test('the time zone of the device is sent as tz', () async {
    await tokens.write('secret');
    final api = ApiClient(
      baseUrl: Uri.parse('https://api.test/api/v1'),
      tokens: tokens,
      timeZone: () async => 'America/Lima',
      http: MockClient((request) async {
        requests.add(request);
        return http.Response('{"goals": []}', 200);
      }),
    );

    expect(await api.listGoals(), isEmpty);

    expect(requests.single.url.queryParameters, {'tz': 'America/Lima'});
    expect(requests.single.headers['Authorization'], 'Bearer secret');
  });

  // Only inside the workspace (ADR-005): the app CI does not have the main repo.
  final contract = File('../contracts/openapi.json');
  test('the client covers every operation of the contract', () async {
    final document =
        jsonDecode(contract.readAsStringSync()) as Map<String, Object?>;
    final paths = document['paths']! as Map<String, Object?>;
    final expected = {
      for (final MapEntry(key: path, value: operations) in paths.entries)
        for (final method in (operations! as Map<String, Object?>).keys)
          '${method.toUpperCase()} /api/v1$path',
    };

    final api = client(500);
    final calls = [
      () => api.requestEmailCode('a@b.c', _consents),
      () => api.verifyEmailCode(
        email: 'a@b.c',
        challengeId: 'c',
        code: '1',
        consents: _consents,
      ),
      () => api.startGuest(),
      () => api.saveGuestProgress(
        email: 'a@b.c',
        challengeId: 'c',
        code: '1',
        consents: _consents,
      ),
      () => api.logout(),
      () => api.listAreas(),
      () => api.createArea(name: 'n', icon: 'i'),
      () => api.updateArea('{id}', active: true),
      () => api.listMetrics(areaId: 'a'),
      () => api.getMetric('{id}'),
      () => api.activateMetric('{id}', active: true),
      () => api.metricProgress('{id}'),
      () => api.areaTrends(),
      () => api.pet(),
      () => api.weights(),
      () => api.saveWeights({'a': 5}, mode: 'from_today'),
      () => api.overallProgress(),
      () => api.exportData(),
      () => api.linkGuest(
        email: 'a@b.co',
        challengeId: 'c',
        code: '1',
        consents: const Consents(terms: true, privacy: true),
      ),
      () => api.deletion(),
      () => api.requestDeletion(),
      () => api.cancelDeletion(),
      () => api.listGoals(),
      () => api.createGoal(title: 't', kind: GoalKind.oneOff),
      () => api.createRecord(const NewRecord(areaId: 'a', source: 'manual')),
      () => api.getRecord('{id}'),
      () => api.correctRecord(
        '{id}',
        const NewRecord(areaId: 'a', source: 'manual'),
      ),
      () => api.interpret('x'),
      () => api.transcribe(Uint8List(1)),
      () => api.areaDetail('{id}'),
      () => api.home(),
      () => api.completeNudge('{id}'),
      () => api.swapNudge('{id}'),
      () => api.coachMessages(),
      () => api.sendCoachMessage('x'),
      () => api.explainInsight('{id}'),
      () => api.answerProposal('{id}', accept: true),
      () => api.answerProposal('{id}', accept: false),
      () => api.getSettings(),
      () => api.updateSettings(theme: 'dark'),
      () => api.listNotifications(),
      () => api.readNotification('{id}'),
      () => api.readAllNotifications(),
    ];
    for (final call in calls) {
      await expectLater(call(), throwsA(isA<ApiException>()));
    }

    expect({
      for (final r in requests)
        '${r.method} ${Uri.decodeComponent(r.url.path)}',
    }, expected);
  }, skip: contract.existsSync() ? false : 'main repo not checked out');
}
