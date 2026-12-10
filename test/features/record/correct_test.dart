import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../areas/areas_test.dart' show detail;
import '../auth/fake_api.dart';
import '../metrics/metrics_test.dart' show metric, record;

void main() {
  testWidgets('correcting a record saves a new version (AC-25)', (
    tester,
  ) async {
    final api = FakeApi();
    api.replies['GET /areas'] = (
      200,
      {
        'areas': [area('a1', 'Sleep', icon: 'sleep', active: true)],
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
        'records': [record('r1', 7.5)],
      },
    );
    final current = {
      ...record('r1', 7.5),
      'version': 2,
      'payload': {'quality': 4},
    };
    api.replies['/records/r1'] = (
      200,
      {
        'record': current,
        'versions': [current, record('r1', 6)],
      },
    );
    api.replies['/records/r1/versions'] = (201, current);

    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Areas');
    await tapText(tester, 'Sleep');
    await tapText(tester, 'Metrics');
    await tapText(tester, 'Hours slept');
    await tapText(tester, '7.5 h');

    expect(screen('/records'), findsOneWidget);
    expect(find.text('Previous versions'), findsOneWidget);
    expect(find.textContaining('6 h'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('value-0')), '8');
    await tester.pump();
    await tapText(tester, 'Save');

    expect(api.body('/records/r1/versions'), {
      'area_id': 'a1',
      'source': 'manual',
      'value': 8,
      'unit': 'h',
      'knowledge_state': 'confirmed',
      'payload': {'quality': 4},
      'tz': 'America/Lima',
    });
    expect(screen('/records'), findsNothing);
  });
}
