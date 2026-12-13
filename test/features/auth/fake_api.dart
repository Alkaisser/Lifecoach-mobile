import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lifecoach/app/app.dart';
import 'package:lifecoach/core/api/api.dart';
import 'package:material_ui/material_ui.dart';

/// Answers by `METHOD path`, or by path for any method; [replies] can be changed
/// during a test.
class FakeApi {
  final requests = <http.Request>[];
  final replies = <String, (int, Object?)>{
    '/auth/guest': (
      201,
      {
        'token': 'guest-token',
        'is_guest': true,
        'guest_expires_at': fromNow(const Duration(days: 14)),
      },
    ),
    '/auth/email/code': (202, challenge('challenge-1')),
    '/auth/guest/link': (200, {'token': 'user-token'}),
    '/auth/email/verify': (
      200,
      {'token': 'user-token', 'is_guest': false, 'created': true},
    ),
    '/auth/guest/save-progress': (200, {'is_guest': false}),
    '/auth/logout': (204, null),
    '/home': (200, {'empty': true, 'areas': <Object?>[]}),
    '/metrics/catalog': (200, {'metrics': <Object?>[]}),
    '/progress/areas': (200, {'areas': <Object?>[]}),
    'GET /areas': (
      200,
      {
        'areas': [
          area('a1', 'Sleep', icon: 'sleep'),
          area('a2', 'Studies', icon: 'studies'),
        ],
      },
    ),
  };

  /// Every call fails as without a network.
  bool offline = false;

  /// Calls to these paths fail as without a network; the rest work.
  final unreachable = <String>{};

  /// Answers wait for it, to look at the app in the meantime.
  Future<void>? hold;

  List<String> get paths => [for (final r in requests) _path(r)];

  Map<String, Object?> body(String path) => jsonDecode(
    requests.lastWhere((r) => _path(r) == path && r.body.isNotEmpty).body,
  ) as Map<String, Object?>;

  void fail(String path, int status, String code) => replies[path] = (
    status,
    {'status': status, 'code': code, 'message_key': 'errors.$code'},
  );

  static String _path(http.Request r) => r.url.path.replaceFirst('/api/v1', '');

  Future<http.Response> handle(http.Request request) async {
    if (offline || unreachable.contains(_path(request))) {
      throw http.ClientException('offline');
    }
    requests.add(request);
    await hold;
    final path = _path(request);
    final (status, body) =
        replies['${request.method} $path'] ?? replies[path] ?? (404, null);
    return http.Response(body == null ? '' : jsonEncode(body), status);
  }
}

Map<String, Object?> area(
  String id,
  String name, {
  String icon = 'personal',
  bool active = false,
}) => {
  'id': id,
  'slug': id,
  'name': name,
  'icon': icon,
  'origin': 'official',
  'record_type': 'note',
  'aspiration': null,
  'active': active,
  'priority_rank': null,
};

Map<String, Object?> challenge(String id) => {
  'challenge_id': id,
  'code_length': 6,
  'resend_after_seconds': 60,
  'expires_in_seconds': 600,
};

String fromNow(Duration offset) =>
    DateTime.now().add(offset).toUtc().toIso8601String();

const storage = FlutterSecureStorage();

/// Starts the app in English with [stored] as the content of the secure storage.
Future<void> pumpApp(
  WidgetTester tester,
  FakeApi api, {
  Map<String, String> stored = const {},
  List<Override> overrides = const [],
}) async {
  tester.platformDispatcher.localesTestValue = [const Locale('en')];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  FlutterSecureStorage.setMockInitialValues({...stored});
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('lifecoach/device'),
    (call) async => 'America/Lima',
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        httpClientProvider.overrideWithValue(MockClient(api.handle)),
        ...overrides,
      ],
      child: const LifeCoachApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder screen(String path) => find.byKey(ValueKey(path));

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

/// Fills the email and accepts terms and privacy.
Future<void> fillEmail(WidgetTester tester, String email) async {
  await tester.enterText(find.byType(TextField), email);
  await tapText(tester, 'I accept the terms of use');
  await tapText(tester, 'I accept the privacy policy');
}

Future<void> enterCode(WidgetTester tester, String code) async {
  await tester.enterText(find.byType(TextField), code);
  await tester.pump();
}
