import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_api.dart';
import '../home/home_test.dart' show trend;

(int, Object?) detail(
  String level, {
  List<Object?> days = const [],
  List<Object?> records = const [],
}) => (
  200,
  {
    'level': level,
    'area': area('a1', 'Sleep', icon: 'sleep', active: true),
    'trend': 'stable',
    'days_with_data': 2,
    'metrics': [
      {
        'metric_id': 'm1',
        'name': 'Hours slept',
        'description': 'Time asleep.',
        'unit': 'h',
        'aggregation': 'sum',
        'active': true,
        'week_total': 14.5,
        'days_with_data': 2,
        if (days.isNotEmpty) 'days': days,
        if (level == 'analytical')
          'formula': {
            'version': 2,
            'expression': 'sum(duration)',
            'params': <String, Object?>{},
            'valid_from': '2026-11-01T00:00:00Z',
          },
      },
      {
        'metric_id': 'm2',
        'name': 'Naps',
        'description': 'Naps taken.',
        'unit': 'times',
        'aggregation': 'count',
        'active': true,
        'week_total': null,
        'days_with_data': 0,
      },
    ],
    if (records.isNotEmpty) 'records': records,
  },
);

FakeApi areasApi() {
  final api = FakeApi();
  api.replies['GET /areas'] = (
    200,
    {
      'areas': [area('a1', 'Sleep', icon: 'sleep', active: true)],
    },
  );
  api.replies['/progress/areas'] = (
    200,
    {
      'areas': [trend('a1', 'Sleep', 'stable')],
    },
  );
  api.replies['/areas/a1/detail'] = detail('essential');
  return api;
}

Future<void> openArea(WidgetTester tester, FakeApi api) async {
  await pumpApp(tester, api, stored: {'session_token': 't'});
  await tapText(tester, 'Areas');
  await tapText(tester, 'Sleep');
}

void main() {
  late FakeApi api;

  setUp(() => api = areasApi());

  testWidgets('the hub says how each followed area goes', (tester) async {
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Areas');

    expect(find.text('Sleep'), findsOneWidget);
    expect(find.text('Steady'), findsOneWidget);
  });

  testWidgets('an area opens at the essential level (AC-28)', (tester) async {
    await openArea(tester, api);

    expect(screen('/area'), findsOneWidget);
    expect(api.requests.last.url.queryParameters, {
      'tz': 'America/Lima',
      'level': 'essential',
    });
    expect(find.text('Steady'), findsOneWidget);
    expect(find.text('2 of the last 7 days with data'), findsOneWidget);
    expect(find.text('Last 7 days: 14.5 h'), findsOneWidget);
    expect(find.text('No data in the last 7 days'), findsOneWidget);
  });

  testWidgets('the area leads to its metric catalog', (tester) async {
    await openArea(tester, api);
    await tapText(tester, 'Metrics');

    expect(screen('/metrics'), findsOneWidget);
  });
}
