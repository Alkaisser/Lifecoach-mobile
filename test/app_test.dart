import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecoach/app/app.dart';
import 'package:http/testing.dart';
import 'package:lifecoach/app/theme.dart';
import 'package:lifecoach/core/api/api.dart';
import 'package:material_ui/material_ui.dart';

import 'features/auth/fake_api.dart' show FakeApi;

Future<void> pumpApp(WidgetTester tester) async {
  // Home loads data: answer it without a network or a native side.
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('lifecoach/device'),
    (call) async => 'America/Lima',
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        httpClientProvider.overrideWithValue(MockClient(FakeApi().handle)),
      ],
      child: const LifeCoachApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder screen(String path) => find.byKey(ValueKey(path));

Finder tab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void useSystemLocale(WidgetTester tester, Locale locale) {
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
}

void main() {
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({'session_token': 't'}),
  );

  group('navigation', () {
    testWidgets('starts on /home and switches between the four tabs', (
      tester,
    ) async {
      useSystemLocale(tester, const Locale('en'));
      await pumpApp(tester);
      expect(screen('/home'), findsOneWidget);

      for (final (label, path) in [
        ('Areas', '/areas'),
        ('Coach', '/coach'),
        ('Profile', '/profile'),
        ('Home', '/home'),
      ]) {
        await tester.tap(tab(label));
        await tester.pumpAndSettle();
        expect(screen(path), findsOneWidget, reason: path);
      }
    });

    testWidgets('+ opens /record as a modal and closing it keeps the tab', (
      tester,
    ) async {
      useSystemLocale(tester, const Locale('en'));
      await pumpApp(tester);
      await tester.tap(tab('Coach'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('record-plus')));
      await tester.pumpAndSettle();
      expect(screen('/record'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(screen('/coach'), findsOneWidget);
    });
  });

  group('system settings (AC-43, NFR-8, NFR-10)', () {
    for (final (locale, home) in [
      (const Locale('es', 'PE'), 'Inicio'),
      (const Locale('en', 'US'), 'Home'),
      (const Locale('fr'), 'Home'),
    ]) {
      testWidgets('uses $home for the system locale $locale', (tester) async {
        useSystemLocale(tester, locale);
        await pumpApp(tester);
        expect(tab(home), findsOneWidget);
      });
    }

    for (final (brightness, tokens) in [
      (Brightness.light, AppTokens.light),
      (Brightness.dark, AppTokens.dark),
    ]) {
      testWidgets('applies the ${brightness.name} system theme', (
        tester,
      ) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(tester);

        final theme = Theme.of(tester.element(screen('/home')));
        expect(theme.extension<AppTokens>(), tokens);
        expect(theme.scaffoldBackgroundColor, tokens.background);
      });
    }

    testWidgets('respects a doubled system font scale without overflowing', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester);

      final context = tester.element(screen('/home'));
      expect(MediaQuery.textScalerOf(context).scale(10), 20);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap targets are large enough and labelled', (tester) async {
      await pumpApp(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  });
}
