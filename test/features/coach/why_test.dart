import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_api.dart';
import 'coach_replies.dart';

void main() {
  late FakeApi api;

  setUp(() {
    api = FakeApi();
    api.replies['GET /coach/messages'] = (
      200,
      {
        'messages': [
          message('1', 'You sleep less', label: 'hypothesis', insightId: 'i1'),
        ],
      },
    );
    api.replies['/insights/i1/explanation'] = (
      200,
      {
        'insight_id': 'i1',
        'label': 'hypothesis',
        'text': 'You sleep less',
        'confidence': 0.6,
        'association_only': true,
        'period': {'from': '2026-12-01', 'to': '2026-12-07'},
        'metrics': [
          {
            'metric_id': 'm1',
            'name': 'Hours slept',
            'unit': 'h',
            'aggregation': 'sum',
            'expression': 'sum(value)',
            'formula_version': 1,
            'total': 30,
            'days_with_data': 5,
          },
        ],
        'records': [
          {
            'record_id': 'r1',
            'version': 1,
            'area_name': 'Sleep',
            'type': 'sleep',
            'value': 5,
            'unit': 'h',
            'knowledge_state': 'confirmed',
            'local_date': '2026-12-02',
            'occurred_start': null,
            'source': 'voice',
            'stt_engine': 'device',
            'provenance': 'inferred_confirmed',
            'source_span': 'slept five hours',
          },
        ],
      },
    );
  });

  testWidgets('goes down in five steps to where it comes from (AC-19)', (
    tester,
  ) async {
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Coach');
    await tapText(tester, 'Why do I say it?');

    expect(find.text('Confidence: 60%'), findsOneWidget);
    expect(find.textContaining('not a cause'), findsOneWidget);
    expect(find.textContaining('slept five hours'), findsNothing);

    await tapText(tester, '1. Period');
    expect(find.text('2026-12-01 – 2026-12-07'), findsOneWidget);
    await tapText(tester, '2. Metrics');
    expect(find.text('Hours slept: 30 h'), findsOneWidget);
    await tapText(tester, '3. How it is calculated');
    expect(find.textContaining('sum(value)'), findsOneWidget);
    await tapText(tester, '4. Records');
    expect(find.text('Sleep: 5 h'), findsOneWidget);
    await tapText(tester, '5. Origin');
    expect(find.text('Voice · Inferred and confirmed by you'), findsOneWidget);
    expect(find.textContaining('slept five hours'), findsOneWidget);
  });

  testWidgets('the observation of Home can be explained too', (tester) async {
    api.replies['/home'] = (
      200,
      {
        'empty': false,
        'areas': <Object?>[],
        'observation': {
          'insight_id': 'i1',
          'label': 'observation',
          'text': 'You sleep less',
        },
      },
    );
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Why do I say it?');

    expect(screen('/why'), findsOneWidget);
  });
}
