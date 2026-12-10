import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/fake_api.dart';
import '../metrics/metrics_test.dart' show metric;

Map<String, Object?> goal(
  String title, {
  String status = 'active',
  List<Object?>? progress,
}) => {
  'id': title,
  'title': title,
  'intent': null,
  'kind': progress == null ? 'one_off' : 'recurring',
  'status': status,
  'consistency_window_days': null,
  'created_at': '2026-12-01T00:00:00Z',
  'metrics': <Object?>[],
  'progress': progress,
};

Map<String, Object?> progress(double? current) => {
  'metric_id': 'm1',
  'current_value': current,
  'target_value': 49.0,
  'unit': 'h',
  'met': current == null ? null : current >= 49,
};

void main() {
  late FakeApi api;

  setUp(() {
    api = FakeApi();
    api.replies['/metrics/catalog'] = (
      200,
      {
        'metrics': [metric(active: true)],
      },
    );
    api.replies['GET /goals'] = (200, {'goals': <Object?>[]});
    api.replies['POST /goals'] = (201, goal('Rest'));
  });

  void reply(List<Object?> goals) =>
      api.replies['GET /goals'] = (200, {'goals': goals});

  Future<void> openGoals(WidgetTester tester) async {
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Areas');
    await tapText(tester, 'Goals');
  }

  testWidgets('a free goal shows no quantified progress (AC-32)', (
    tester,
  ) async {
    reply([goal('Be calmer')]);
    await openGoals(tester);

    expect(screen('/goals'), findsOneWidget);
    expect(
      api.requests.lastWhere((r) => r.url.path.endsWith('/goals')).url.query,
      'tz=America%2FLima',
    );
    expect(find.text('Be calmer'), findsOneWidget);
    expect(find.text('In progress'), findsOneWidget);
    expect(find.textContaining('of 49'), findsNothing);
  });

  testWidgets('a quantified goal shows where it stands', (tester) async {
    reply([
      goal('Sleep well', progress: [progress(30.5)]),
      goal('Nap', progress: [progress(null)]),
      goal('Done', status: 'achieved'),
    ]);
    await openGoals(tester);

    expect(find.text('Hours slept: 30.5 of 49 h'), findsOneWidget);
    expect(find.text('Hours slept: no data yet, target 49 h'), findsOneWidget);
    expect(find.text('Achieved'), findsOneWidget);
  });

  testWidgets('a goal in maintenance is not shown as a setback (AC-33)', (
    tester,
  ) async {
    reply([
      goal('Sleep well', status: 'maintenance', progress: [progress(3)]),
    ]);
    await openGoals(tester);

    expect(find.text('In maintenance: you keep it up'), findsOneWidget);
    expect(find.textContaining('of 49'), findsNothing);
  });

  testWidgets('creates a free goal', (tester) async {
    await openGoals(tester);
    await tapText(tester, 'New goal');
    await tester.enterText(find.byType(TextField), 'Rest');
    await tester.pump();
    reply([goal('Rest')]);
    await tapText(tester, 'Create goal');

    expect(api.body('/goals'), {'title': 'Rest', 'kind': 'one_off'});
    expect(screen('/goals'), findsOneWidget);
    expect(find.text('Rest'), findsOneWidget);
  });

  testWidgets('creates a quantified recurring goal', (tester) async {
    await openGoals(tester);
    await tapText(tester, 'New goal');
    await tester.enterText(find.byType(TextField), 'Sleep well');
    await tapText(tester, 'Recurring');
    await tapText(tester, 'Hours slept');
    await tester.enterText(find.byType(TextField).last, '7,5');
    await tapText(tester, 'Per day');
    await tapText(tester, 'Create goal');

    expect(api.body('/goals'), {
      'title': 'Sleep well',
      'kind': 'recurring',
      'metrics': [
        {'metric_id': 'm1', 'target_value': 7.5, 'period': 'day'},
      ],
    });
  });

  testWidgets('a chosen metric needs a target', (tester) async {
    await openGoals(tester);
    await tapText(tester, 'New goal');
    await tester.enterText(find.byType(TextField), 'Sleep well');
    await tapText(tester, 'Hours slept');
    await tapText(tester, 'Create goal');

    expect(api.requests.where((r) => r.method == 'POST'), isEmpty);
  });
}
