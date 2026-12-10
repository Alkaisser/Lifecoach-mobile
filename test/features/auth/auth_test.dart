import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_api.dart';

bool enabled(WidgetTester tester, String label) => tester
    .widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    )
    .enabled;

Future<void> openCodeScreen(WidgetTester tester) async {
  await tapText(tester, 'Sign in with email');
  await fillEmail(tester, 'ana@example.com');
  await tapText(tester, 'Send code');
}

void main() {
  late FakeApi api;

  setUp(() => api = FakeApi());

  testWidgets('without a session the app starts on /welcome', (tester) async {
    await pumpApp(tester, api);

    expect(screen('/welcome'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('with a stored token the app starts on /home', (tester) async {
    await pumpApp(tester, api, stored: {'session_token': 't'});

    expect(screen('/home'), findsOneWidget);
  });

  testWidgets('trying without an account asks nothing and enters (AC-1)', (
    tester,
  ) async {
    await pumpApp(tester, api);
    await tapText(tester, 'Try without an account');

    expect(screen('/onboarding/areas'), findsOneWidget);
    expect(api.paths, ['/auth/guest', '/me/settings', '/areas']);
    expect(api.requests.first.body, isEmpty);
    expect(await storage.read(key: 'session_token'), 'guest-token');
    expect(await storage.read(key: 'guest_expires_at'), isNotNull);
  });

  testWidgets('no code is asked without terms and privacy (AC-6)', (
    tester,
  ) async {
    await pumpApp(tester, api);
    await tapText(tester, 'Sign in with email');
    await tester.enterText(find.byType(TextField), 'ana@example.com');
    await tester.pump();
    expect(enabled(tester, 'Send code'), isFalse);

    await tapText(tester, 'I accept the terms of use');
    expect(enabled(tester, 'Send code'), isFalse);

    await tapText(tester, 'I accept the privacy policy');
    expect(enabled(tester, 'Send code'), isTrue);
    expect(api.requests, isEmpty);
  });

  testWidgets('signs in with the emailed code (AC-5)', (tester) async {
    await pumpApp(tester, api);
    await openCodeScreen(tester);
    expect(screen('/code'), findsOneWidget);
    expect(api.body('/auth/email/code'), {
      'email': 'ana@example.com',
      'consents': {'terms': true, 'privacy': true, 'news': false},
    });

    await enterCode(tester, '123456');
    await tapText(tester, 'Verify');

    expect(screen('/onboarding/areas'), findsOneWidget);
    expect(api.body('/auth/email/verify'), {
      'email': 'ana@example.com',
      'challenge_id': 'challenge-1',
      'code': '123456',
      'consents': {'terms': true, 'privacy': true, 'news': false},
    });
    expect(await storage.read(key: 'session_token'), 'user-token');
    expect(await storage.read(key: 'guest_expires_at'), isNull);
  });

  testWidgets('signing in again goes to /home', (tester) async {
    api.replies['/auth/email/verify'] = (
      200,
      {'token': 'user-token', 'is_guest': false, 'created': false},
    );
    await pumpApp(tester, api);
    await openCodeScreen(tester);
    await enterCode(tester, '123456');
    await tapText(tester, 'Verify');

    expect(screen('/home'), findsOneWidget);
  });

  testWidgets('news is a separate, optional consent (AC-6)', (tester) async {
    await pumpApp(tester, api);
    await tapText(tester, 'Sign in with email');
    await fillEmail(tester, 'ana@example.com');
    await tapText(tester, 'Send me news (optional)');
    await tapText(tester, 'Send code');

    expect(api.body('/auth/email/code')['consents'], {
      'terms': true,
      'privacy': true,
      'news': true,
    });
  });

  testWidgets('resends after the cooldown and uses the new challenge (AC-5)', (
    tester,
  ) async {
    await pumpApp(tester, api);
    await openCodeScreen(tester);
    expect(enabled(tester, 'Resend code in 60 s'), isFalse);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Resend code in 59 s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 59));

    api.replies['/auth/email/code'] = (202, challenge('challenge-2'));
    await tapText(tester, 'Resend code');
    expect(enabled(tester, 'Resend code in 60 s'), isFalse);

    await enterCode(tester, '123456');
    await tapText(tester, 'Verify');
    expect(api.body('/auth/email/verify')['challenge_id'], 'challenge-2');
  });

  testWidgets('API errors are shown translated', (tester) async {
    await pumpApp(tester, api);
    await openCodeScreen(tester);
    api.fail('/auth/email/verify', 401, 'invalid_code');

    await enterCode(tester, '000000');
    await tapText(tester, 'Verify');

    expect(screen('/code'), findsOneWidget);
    expect(find.text('That code is not valid or has expired.'), findsOneWidget);
  });

  testWidgets('errors are shown in Spanish too', (tester) async {
    api.fail('/auth/guest', 429, 'rate_limited');
    await pumpApp(tester, api);
    tester.platformDispatcher.localesTestValue = [const Locale('es')];
    await tester.pumpAndSettle();

    await tapText(tester, 'Probar sin cuenta');

    expect(
      find.text('Demasiados intentos. Espera un momento.'),
      findsOneWidget,
    );
  });

  testWidgets('logout forgets the session, even when the call fails', (
    tester,
  ) async {
    api.fail('/auth/logout', 500, 'internal');
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Profile');
    await tapText(tester, 'Sign out');

    expect(screen('/welcome'), findsOneWidget);
    expect(api.paths.where((path) => path.startsWith('/auth/')), [
      '/auth/logout',
    ]);
    expect(await storage.read(key: 'session_token'), isNull);
  });

  testWidgets('a guest confirms before signing out', (tester) async {
    await pumpApp(tester, api);
    await tapText(tester, 'Try without an account');
    await tapText(tester, 'Skip');
    await tapText(tester, 'Profile');

    await tapText(tester, 'Sign out');
    await tapText(tester, 'Cancel');
    expect(screen('/profile'), findsOneWidget);

    await tapText(tester, 'Sign out');
    await tapText(tester, 'Sign out and lose my data');
    expect(screen('/welcome'), findsOneWidget);
  });

  testWidgets('a rejected token signs out of the device', (tester) async {
    api.fail('/home', 401, 'invalid_token');
    await pumpApp(tester, api, stored: {'session_token': 'old'});

    expect(screen('/welcome'), findsOneWidget);
    expect(await storage.read(key: 'session_token'), isNull);
    expect(api.paths, isNot(contains('/auth/logout')));
  });
}
