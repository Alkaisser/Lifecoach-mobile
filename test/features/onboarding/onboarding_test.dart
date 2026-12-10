import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/fake_api.dart';
import '../profile/settings_reply.dart';

void main() {
  late FakeApi api;

  setUp(() => api = FakeApi());

  Future<void> enterAsGuest(WidgetTester tester) async {
    await pumpApp(tester, api);
    await tapText(tester, 'Try without an account');
  }

  testWidgets('follows the chosen areas, then asks depth and coach', (
    tester,
  ) async {
    api.replies['PATCH /areas/a1'] = (200, area('a1', 'Sleep', active: true));
    await enterAsGuest(tester);

    await tapText(tester, 'Sleep');
    await tapText(tester, 'Continue');

    expect(screen('/onboarding/depth'), findsOneWidget);
    expect(api.body('/areas/a1'), {'active': true});
    expect(api.paths, isNot(contains('/areas/a2')));

    api.replies['PATCH /me/settings'] = settingsReply();
    expect(find.text('Analytic'), findsNothing, reason: 'never a default');
    await tapText(tester, 'Functional');
    await tapText(tester, 'Suggest');
    await tapText(tester, 'Start');

    expect(screen('/home'), findsOneWidget);
    expect(api.body('/me/settings'), {
      'default_depth': 'functional',
      'coach': {'intervention': 2},
    });
  });

  testWidgets('a failed save stays on the areas and says why', (tester) async {
    api.fail('PATCH /areas/a1', 500, 'internal');
    await enterAsGuest(tester);

    await tapText(tester, 'Sleep');
    await tapText(tester, 'Continue');

    expect(screen('/onboarding/areas'), findsOneWidget);
    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
  });

  testWidgets('the areas can be asked again after a failure', (tester) async {
    final areas = api.replies['GET /areas']!;
    api.fail('GET /areas', 500, 'internal');
    await enterAsGuest(tester);
    expect(find.text('Sleep'), findsNothing);

    api.replies['GET /areas'] = areas;
    await tapText(tester, 'Try again');

    expect(find.text('Sleep'), findsOneWidget);
  });

  testWidgets('creates an own area with an aspiration (AC-9)', (tester) async {
    api.replies['POST /areas'] = (201, area('a3', 'Piano', active: true));
    await enterAsGuest(tester);
    await tapText(tester, 'Create my own area');
    expect(screen('/onboarding/custom-area'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Piano');
    await tester.enterText(find.byType(TextField).last, 'Play one song');
    await tapText(tester, 'Music');
    api.replies['GET /areas'] = (
      200,
      {
        'areas': [area('a3', 'Piano', active: true)],
      },
    );
    await tapText(tester, 'Create area');
    expect(screen('/metrics'), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();

    expect(api.body('/areas'), {
      'name': 'Piano',
      'icon': 'music',
      'aspiration': 'Play one song',
    });
    expect(find.text('Piano'), findsOneWidget);
  });

  testWidgets('the areas tab lists the followed areas (AC-9)', (tester) async {
    api.replies['GET /areas'] = (
      200,
      {
        'areas': [
          area('a1', 'Sleep', icon: 'sleep', active: true),
          area('a2', 'Studies'),
        ],
      },
    );
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Areas');

    expect(find.text('Sleep'), findsOneWidget);
    expect(find.text('Studies'), findsNothing);
    expect(find.text('Create my own area'), findsOneWidget);
  });
}
