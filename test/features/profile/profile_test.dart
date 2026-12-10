import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/fake_api.dart';
import 'settings_reply.dart';

void main() {
  late FakeApi api;

  setUp(() {
    api = FakeApi();
    api.replies['/me/settings'] = settingsReply();
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Profile');
  }

  Future<void> choose(WidgetTester tester, String row, String label) async {
    final chip = find.descendant(
      of: find.byKey(ValueKey(row)),
      matching: find.text(label),
    );
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  testWidgets('each coach control is saved on its own (AC-39)', (tester) async {
    await open(tester);

    for (final control in [
      'inference',
      'intervention',
      'autonomy',
      'tolerance',
    ]) {
      await choose(tester, control, '3');
      expect(api.body('/me/settings'), {
        'coach': {control: 3},
      });
    }
  });

  testWidgets('theme, language and text size apply to the whole app (AC-43)', (
    tester,
  ) async {
    api.replies['GET /me/settings'] = settingsReply(
      theme: 'dark',
      language: 'es',
      textScale: 1.3,
    );
    await pumpApp(tester, api, stored: {'session_token': 't'});

    final context = tester.element(screen('/home'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(MediaQuery.textScalerOf(context).scale(10), 13);
    expect(find.text('Inicio'), findsOneWidget);
    await tapText(tester, 'Perfil');
    expect(api.requests.last.headers['Accept-Language'], 'es');

    api.replies['PATCH /me/settings'] = settingsReply(theme: 'light');
    await choose(tester, 'theme', 'Claro');

    expect(api.body('/me/settings'), {'theme': 'light'});
    final profile = tester.element(screen('/profile'));
    expect(Theme.of(profile).brightness, Brightness.light);
    expect(find.text('Profile'), findsWidgets);
  });

  testWidgets('the text multiplier adds to the system one', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    api.replies['GET /me/settings'] = settingsReply(textScale: 2);
    await pumpApp(tester, api, stored: {'session_token': 't'});

    final context = tester.element(screen('/home'));
    expect(MediaQuery.textScalerOf(context).scale(10), 30);
  });

  testWidgets('chooses language, text size and depth', (tester) async {
    await open(tester);

    await choose(tester, 'language', 'Español');
    expect(api.body('/me/settings'), {'language': 'es'});
    await choose(tester, 'textScale', '130%');
    expect(api.body('/me/settings'), {'text_scale': 1.3});
    await choose(tester, 'depth', 'Functional');
    expect(api.body('/me/settings'), {'default_depth': 'functional'});
    expect(find.text('Analytic'), findsNothing);
  });

  testWidgets('ranks the followed areas by priority', (tester) async {
    api.replies['GET /areas'] = (
      200,
      {
        'areas': [area('a1', 'Sleep', active: true), area('a2', 'Studies')],
      },
    );
    api.replies['PATCH /areas/a1'] = (200, area('a1', 'Sleep', active: true));
    await open(tester);

    await choose(tester, 'priority-a1', '1');

    expect(api.body('/areas/a1'), {'priority_rank': 1});
    expect(find.text('Studies'), findsNothing);
  });

  testWidgets('an area opens at the default depth', (tester) async {
    api.replies['GET /me/settings'] = settingsReply(depth: 'functional');
    api.replies['GET /areas'] = (
      200,
      {
        'areas': [area('a1', 'Sleep', active: true)],
      },
    );
    api.replies['/areas/a1/detail'] = (
      200,
      {
        'area': area('a1', 'Sleep', active: true),
        'trend': 'stable',
        'days_with_data': 3,
        'metrics': <Object?>[],
      },
    );
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Areas');
    await tapText(tester, 'Sleep');

    final detail = api.requests.lastWhere(
      (r) => r.url.path.endsWith('/detail'),
    );
    expect(detail.url.queryParameters['level'], 'functional');
  });
}
