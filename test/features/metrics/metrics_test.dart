import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../areas/areas_test.dart' show detail;
import '../auth/fake_api.dart';

Map<String, Object?> metric({bool active = false}) => {
  'id': 'm1',
  'area_id': 'a1',
  'slug': 'hours-slept',
  'name': 'Hours slept',
  'description': 'Time asleep each night.',
  'unit': 'h',
  'aggregation': 'sum',
  'record_type': 'sleep',
  'origin': 'official',
  'active': active,
  'config': <String, Object?>{},
  'formula': {
    'version': 2,
    'expression': 'sum(duration)',
    'params': <String, Object?>{},
    'valid_from': '2026-11-01T00:00:00Z',
  },
};

Map<String, Object?> record(String date, double? value) => {
  'id': date,
  'version': 1,
  'area_id': 'a1',
  'local_date': date,
  'value': value,
  'unit': 'h',
  'knowledge_state': value == null ? 'unknown' : 'confirmed',
};

void main() {
  late FakeApi api;

  setUp(() {
    api = FakeApi();
    api.replies['GET /areas'] = (
      200,
      {
        'areas': [area('a1', 'Sleep', active: true)],
      },
    );
    api.replies['/areas/a1/detail'] = detail('essential');
    api.replies['/metrics/catalog'] = (
      200,
      {
        'metrics': [metric()],
      },
    );
    api.replies['/metrics/m1'] = (
      200,
      {
        ...metric(),
        'records': [record('2026-12-09', 7.5), record('2026-12-08', null)],
      },
    );
    api.replies['/metrics/m1/activate'] = (200, metric(active: true));
  });

  Future<void> openMetrics(WidgetTester tester) async {
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Areas');
    await tapText(tester, 'Sleep');
    await tapText(tester, 'Metrics');
  }

  testWidgets('only the metrics that are switched on are activated (AC-30)', (
    tester,
  ) async {
    await openMetrics(tester);
    expect(screen('/metrics'), findsOneWidget);
    expect(api.requests.last.url.queryParameters, {'area_id': 'a1'});
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(api.paths, isNot(contains('/metrics/m1/activate')));

    api.replies['/metrics/catalog'] = (
      200,
      {
        'metrics': [metric(active: true)],
      },
    );
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(api.body('/metrics/m1/activate'), {'active': true});
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  testWidgets('a failed toggle is explained', (tester) async {
    api.fail('/metrics/m1/activate', 500, 'internal');
    await openMetrics(tester);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
  });

  testWidgets('the detail shows the four layers (AC-31)', (tester) async {
    await openMetrics(tester);

    await tapText(tester, 'Hours slept');

    for (final text in [
      'Definition',
      'Time asleep each night.',
      'My configuration',
      'Not active',
      'Formula (version 2)',
      'sum(duration)',
      'Records that feed it',
      '2026-12-09',
      '7.5 h',
      'Unknown',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
  });

  testWidgets('a new own area leads to its proposed metrics (AC-9)', (
    tester,
  ) async {
    api.replies['POST /areas'] = (201, area('a1', 'Piano', active: true));
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Areas');
    await tapText(tester, 'Create my own area');
    await tester.enterText(find.byType(TextField).first, 'Piano');
    await tester.pump();
    await tapText(tester, 'Create area');

    expect(screen('/metrics'), findsOneWidget);
    expect(find.text('Hours slept'), findsOneWidget);

    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(screen('/areas'), findsOneWidget);
  });
}
