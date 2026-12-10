import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecoach/core/api/api.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_api.dart';

Map<String, String> guest(Duration left) => {
  'session_token': 'guest-token',
  'guest_expires_at': fromNow(left),
};

Future<void> openFromProfile(WidgetTester tester) async {
  await tapText(tester, 'Profile');
  await tapText(tester, 'Save my progress');
}

Future<void> submit(WidgetTester tester) async {
  await fillEmail(tester, 'ana@example.com');
  await tapText(tester, 'Send code');
  await enterCode(tester, '123456');
  await tapText(tester, 'Verify');
}

void main() {
  late FakeApi api;

  setUp(() => api = FakeApi());

  testWidgets('a guest sees the days left and saves the progress (AC-3)', (
    tester,
  ) async {
    await pumpApp(
      tester,
      api,
      stored: guest(const Duration(days: 9, hours: 1)),
    );
    await tapText(tester, 'Profile');
    expect(find.text('10 days left without an account'), findsOneWidget);

    await tapText(tester, 'Save my progress');
    expect(screen('/save-progress'), findsOneWidget);
    expect(find.byType(CloseButton), findsOneWidget);
    await submit(tester);

    expect(screen('/profile'), findsOneWidget);
    expect(find.text('Save my progress'), findsNothing);
    expect(api.body('/auth/guest/save-progress'), {
      'email': 'ana@example.com',
      'challenge_id': 'challenge-1',
      'code': '123456',
      'consents': {'terms': true, 'privacy': true, 'news': false},
    });
    expect(api.requests.last.headers['Authorization'], 'Bearer guest-token');
    expect(await storage.read(key: 'session_token'), 'guest-token');
    expect(await storage.read(key: 'guest_expires_at'), isNull);
  });

  testWidgets('an account is not offered to save progress', (tester) async {
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Profile');

    expect(find.text('Save my progress'), findsNothing);
  });

  testWidgets('after 14 days the app asks to save to continue (AC-2)', (
    tester,
  ) async {
    await pumpApp(tester, api, stored: guest(const Duration(minutes: -1)));

    expect(screen('/save-progress'), findsOneWidget);
    expect(find.byType(CloseButton), findsNothing);
    expect(find.textContaining('Your data is still here'), findsOneWidget);
    await submit(tester);

    expect(screen('/home'), findsOneWidget);
  });

  testWidgets('an email in use offers to sign into that account', (
    tester,
  ) async {
    api.fail('/auth/guest/save-progress', 409, 'email_in_use');
    await pumpApp(tester, api, stored: guest(const Duration(days: 3)));
    await openFromProfile(tester);
    await submit(tester);
    expect(find.text('That email already has an account.'), findsOneWidget);

    await tapText(tester, 'Sign in to that account');

    expect(screen('/home'), findsOneWidget);
    expect(api.body('/auth/email/verify')['challenge_id'], 'challenge-1');
    expect(api.body('/auth/email/verify')['code'], '123456');
    expect(await storage.read(key: 'session_token'), 'user-token');
    expect(await storage.read(key: 'guest_expires_at'), isNull);
  });

  testWidgets('progress already saved counts as success', (tester) async {
    api.fail('/auth/guest/save-progress', 409, 'not_guest');
    await pumpApp(tester, api, stored: guest(const Duration(days: 3)));
    await openFromProfile(tester);
    await submit(tester);

    expect(screen('/profile'), findsOneWidget);
    expect(await storage.read(key: 'guest_expires_at'), isNull);
  });

  testWidgets('another email can be used from the code step', (tester) async {
    await pumpApp(tester, api, stored: guest(const Duration(minutes: -1)));
    await fillEmail(tester, 'typo@example.com');
    await tapText(tester, 'Send code');

    await tapText(tester, 'Use another email');

    expect(find.text('Send code'), findsOneWidget);
  });

  testWidgets('a revoked session goes back to /welcome', (tester) async {
    api.fail('/auth/guest/save-progress', 401, 'invalid_token');
    await pumpApp(tester, api, stored: guest(const Duration(days: 3)));
    await openFromProfile(tester);
    await submit(tester);

    expect(screen('/welcome'), findsOneWidget);
    expect(await storage.read(key: 'session_token'), isNull);
  });

  testWidgets('403 guest_expired leads to save the progress', (tester) async {
    api.fail('/auth/logout', 403, 'guest_expired');
    await pumpApp(tester, api, stored: guest(const Duration(days: 3)));
    final container = ProviderScope.containerOf(
      tester.element(screen('/home')),
    );

    // Any call can answer it; the app has no other authenticated one yet.
    await expectLater(
      container.read(apiClientProvider).logout(),
      throwsA(isA<ApiException>()),
    );
    await tester.pumpAndSettle();

    expect(screen('/save-progress'), findsOneWidget);
    final expiry = await storage.read(key: 'guest_expires_at');
    expect(DateTime.parse(expiry!).isAfter(DateTime.now()), isFalse);
  });

  testWidgets('sends one random device id that survives sign out', (
    tester,
  ) async {
    await pumpApp(tester, api);
    await tapText(tester, 'Try without an account');
    await tapText(tester, 'Skip');
    await tapText(tester, 'Profile');
    await tapText(tester, 'Sign out');
    await tapText(tester, 'Sign out and lose my data');
    await tapText(tester, 'Try without an account');

    final stored = await storage.read(key: 'device_id');
    expect(stored, matches(r'^[0-9a-f]{32}$'));
    expect({for (final r in api.requests) r.headers['X-Device-Id']}, {stored});
  });
}
