import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lifecoach/core/api/api.dart';
import 'package:lifecoach/core/outbox.dart';

void main() {
  late List<http.Request> requests;
  late List<http.Response Function()> answers;

  ApiClient client() => ApiClient(
    baseUrl: Uri.parse('https://api.test/api/v1'),
    tokens: TokenStore(),
    http: MockClient((request) async {
      requests.add(request);
      return answers.removeAt(0)();
    }),
  );

  http.Response created() => http.Response(
    jsonEncode({
      'id': 'r',
      'version': 1,
      'area_id': 'a',
      'local_date': null,
      'value': null,
      'unit': null,
      'knowledge_state': 'unknown',
    }),
    201,
  );

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'session_token': 't'});
    requests = [];
    answers = [];
  });

  Future<Outbox> filled() async {
    final outbox = Outbox();
    for (final id in ['1', '2', '3']) {
      await outbox.add({'area_id': 'a', 'client_record_id': id});
    }
    return outbox;
  }

  test('a record is queued once and sent oldest first', () async {
    final outbox = await filled();
    await outbox.add({'area_id': 'a', 'client_record_id': '2'});
    expect(await outbox.length, 3);

    answers = [created, created, created];
    expect(await outbox.flush(client()), 3);
    expect(await outbox.length, 0);
    expect(
      [
        for (final r in requests)
          (jsonDecode(r.body) as Map)['client_record_id'],
      ],
      ['1', '2', '3'],
    );
  });

  test('a network failure stops and keeps what is left', () async {
    final outbox = await filled();
    answers = [created, () => http.Response('', 503)];

    expect(await outbox.flush(client()), 1);
    expect(await outbox.length, 2);
  });

  test('a record the API refuses for good does not block the rest', () async {
    final outbox = await filled();
    answers = [
      () => http.Response(
        jsonEncode({
          'status': 422,
          'code': 'invalid',
          'message_key': 'errors.invalid',
        }),
        422,
      ),
      created,
      created,
    ];

    expect(await outbox.flush(client()), 3);
    expect(await outbox.length, 0);
  });
}
