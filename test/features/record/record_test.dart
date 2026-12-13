import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lifecoach/core/outbox.dart';

import '../auth/fake_api.dart';

Map<String, Object?> event(
  String areaId, {
  double? value,
  String? unit = 'h',
}) => {
  'area_id': areaId,
  'area_slug': areaId,
  'area_name': areaId,
  'basis': 'explicit',
  'type': 'activity',
  'value': value,
  'unit': value == null ? null : unit,
  'knowledge_state': value == null ? 'unknown' : 'confirmed',
  'occurred_start': null,
  'occurred_end': null,
  'source_span': 'span of $areaId',
  'tz': 'America/Lima',
};

(int, Object?) proposal(List<Object?> events, {String? question}) => (
  200,
  {
    'version': 'RecordProposal@1',
    'language': 'en',
    'events': events,
    'clarification_question': question,
  },
);

Map<String, Object?> saved(String id) => {
  'id': id,
  'version': 1,
  'area_id': 'studies',
  'local_date': null,
  'value': null,
  'unit': null,
  'knowledge_state': 'unknown',
};

FakeApi recordApi() {
  final api = FakeApi();
  api.replies['GET /areas'] = (
    200,
    {
      'areas': [
        area('studies', 'Studies', icon: 'studies'),
        area('exercise', 'Exercise', icon: 'exercise'),
      ],
    },
  );
  api.replies['/records/interpret'] = proposal([
    event('studies', value: 2),
    event('exercise', value: 1),
  ]);
  api.replies['POST /records'] = (201, saved('r1'));
  return api;
}

Future<void> openRecord(WidgetTester tester, FakeApi api) async {
  await pumpApp(
    tester,
    api,
    stored: {'session_token': 't'},
    overrides: [outboxProvider.overrideWithValue(Outbox())],
  );
  await tester.tap(find.byIcon(Icons.add_circle));
  await tester.pumpAndSettle();
}

Future<void> interpret(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const ValueKey('phrase')), text);
  await tester.pump();
  await tapText(tester, 'Review');
}

/// The one button that saves, whatever the count.
Future<void> tapSave(WidgetTester tester) async {
  final button = find.textContaining(RegExp(r'^Save \d+ activit'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

/// Taps an entry of the `⋮` menu.
Future<void> tapMenu(WidgetTester tester, String entry) async {
  await tester.tap(find.byTooltip('More options'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(entry));
  await tester.pumpAndSettle();
}

List<Map<String, Object?>> savedBodies(FakeApi api) => [
  for (final r in api.requests)
    if (r.method == 'POST' && r.url.path.endsWith('/records'))
      jsonDecode(r.body) as Map<String, Object?>,
];

void main() {
  late FakeApi api;

  setUp(() => api = recordApi());

  testWidgets('proposes several records, editable before saving (AC-22)', (
    tester,
  ) async {
    await openRecord(tester, api);
    await interpret(tester, 'I studied two hours and then trained one');

    expect(api.body('/records/interpret'), {
      'text': 'I studied two hours and then trained one',
      'tz': 'America/Lima',
    });
    // One compact line per record; the fields stay closed until asked for.
    expect(find.textContaining('Studies · '), findsOneWidget);
    expect(find.textContaining('Exercise · '), findsOneWidget);
    expect(find.byKey(const ValueKey('value-0')), findsNothing);
    expect(savedBodies(api), isEmpty);

    await tapText(tester, 'Studies · Study session · 2 h');
    await tester.enterText(find.byKey(const ValueKey('value-0')), '1,5');
    await tapSave(tester);

    final [studies, exercise] = savedBodies(api);
    expect(studies, containsPair('area_id', 'studies'));
    expect(studies, containsPair('value', 1.5));
    expect(studies, containsPair('unit', 'h'));
    expect(studies, containsPair('source', 'text'));
    expect(studies, containsPair('provenance', 'inferred_confirmed'));
    expect(studies, containsPair('knowledge_state', 'confirmed'));
    expect(studies, containsPair('tz', 'America/Lima'));
    expect(studies, containsPair('source_span', 'span of studies'));
    expect(studies['client_record_id'], hasLength(36));
    expect(exercise, containsPair('value', 1));
    expect(screen('/record'), findsNothing);
  });

  testWidgets('does not make up a quantity (AC-23)', (tester) async {
    api.replies['/records/interpret'] = proposal([
      event('studies'),
    ], question: 'How long did you study?');
    await openRecord(tester, api);
    await interpret(tester, 'I studied a lot');

    expect(find.text('How long did you study?'), findsOneWidget);
    await tapSave(tester);

    final body = savedBodies(api).single;
    expect(body, containsPair('knowledge_state', 'unknown'));
    expect(body.keys, isNot(contains('value')));
    expect(body.keys, isNot(contains('unit')));
    expect(body.keys, contains('occurred_start'), reason: 'defaults to now');
  });

  testWidgets('only one row is open at a time', (tester) async {
    await openRecord(tester, api);
    await interpret(tester, 'two things');

    await tester.tap(find.byKey(const ValueKey('draft-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('value-0')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('draft-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('value-0')), findsNothing);
    expect(find.byKey(const ValueKey('value-1')), findsOneWidget);
    expect(find.text('Save 2 activities'), findsOneWidget);
  });

  testWidgets('a removed proposal is not saved', (tester) async {
    await openRecord(tester, api);
    await interpret(tester, 'two things');
    await tester.tap(find.byTooltip('Remove').first);
    await tester.pump();
    await tapSave(tester);

    expect(savedBodies(api).single, containsPair('area_id', 'exercise'));
  });

  testWidgets('retrying after a failure keeps the same record id', (
    tester,
  ) async {
    api.replies['/records/interpret'] = proposal([event('studies', value: 2)]);
    api.fail('POST /records', 503, 'provider_unavailable');
    await openRecord(tester, api);
    await interpret(tester, 'studied');
    await tapSave(tester);

    expect(find.textContaining('not available'), findsOneWidget);
    api.replies['POST /records'] = (201, saved('r1'));
    await tapSave(tester);

    final [first, second] = savedBodies(api);
    expect(second['client_record_id'], first['client_record_id']);
  });

  testWidgets('a record saved without a network is sent later (AC-27)', (
    tester,
  ) async {
    api.replies['/records/interpret'] = proposal([event('studies', value: 2)]);
    await openRecord(tester, api);
    await interpret(tester, 'studied');
    api.unreachable.add('/records');
    await tapSave(tester);

    expect(find.textContaining('sent when there is a network'), findsOneWidget);
    expect(savedBodies(api), isEmpty);

    api.unreachable.clear();
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();

    final [sent] = savedBodies(api);
    expect(sent['area_id'], 'studies');
    expect(sent['client_record_id'], isNotNull);
    // Once sent it is not sent again.
    await tester.pump(const Duration(seconds: 31));
    expect(savedBodies(api), hasLength(1));
  });

  testWidgets('a record can be entered by hand', (tester) async {
    await openRecord(tester, api);
    await tapMenu(tester, 'Enter by hand');

    await tapSave(tester);
    expect(savedBodies(api), isEmpty, reason: 'no area chosen yet');

    await tester.tap(find.text('Area'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exercise').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('value-0')), '30');
    await tester.pump();
    await tapSave(tester);

    final body = savedBodies(api).single;
    expect(body, containsPair('area_id', 'exercise'));
    expect(body, containsPair('value', 30));
    expect(body, containsPair('unit', 'min'));
    expect(body, containsPair('source', 'manual'));
    expect(body, containsPair('provenance', 'declared'));
    expect(body.keys, contains('occurred_start'));
  });
}
