import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/fake_api.dart';
import 'coach_replies.dart';

void main() {
  late FakeApi api;

  setUp(() {
    api = FakeApi();
    api.replies['GET /coach/messages'] = (200, {'messages': <Object?>[]});
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Coach');
  }

  Future<void> send(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
  }

  testWidgets('every reply of Kairos carries its label (AC-13)', (
    tester,
  ) async {
    api.replies['GET /coach/messages'] = (
      200,
      {
        'messages': [
          message('1', 'Hi', role: 'user'),
          message('2', 'You slept 6 h', label: 'observation'),
          message('3', 'Maybe screens', label: 'hypothesis'),
        ],
      },
    );
    await open(tester);

    expect(find.text('Observation'), findsOneWidget);
    expect(find.text('Hypothesis'), findsOneWidget);
    expect(find.text('Hi'), findsOneWidget);
  });

  testWidgets('shows that Kairos is typing while it answers', (tester) async {
    api.replies['POST /coach/messages'] = exchange(
      'Well rested',
      asked: 'How?',
    );
    await open(tester);
    final answered = Completer<void>();
    api.hold = answered.future;

    await send(tester, 'How?');
    await tester.pump();
    expect(find.text('Kairos is typing…'), findsOneWidget);
    expect(find.text('How?'), findsOneWidget);
    answered.complete();
    await tester.pumpAndSettle();

    expect(api.body('/coach/messages')['channel'], 'text');
    expect(find.text('Well rested'), findsOneWidget);
    expect(find.text('Kairos is typing…'), findsNothing);
  });

  testWidgets('a suggested question can be sent with one tap', (tester) async {
    api.replies['POST /coach/messages'] = exchange('Well rested');
    await open(tester);

    await tapText(tester, 'How was my week?');

    expect(api.body('/coach/messages')['text'], 'How was my week?');
  });

  for (final (button, path, status, outcome) in [
    ('Accept', '/proposals/p1/accept', 'accepted', 'Accepted'),
    ('Reject', '/proposals/p1/reject', 'rejected', 'Rejected'),
  ]) {
    testWidgets('a proposal waits until it is answered: $button (AC-20)', (
      tester,
    ) async {
      api.replies['GET /coach/messages'] = (
        200,
        {
          'messages': [
            message(
              '1',
              'Follow Sleep?',
              label: 'proposal',
              proposal: proposalBody(areas: ['Sleep']),
            ),
          ],
        },
      );
      api.replies[path] = (200, proposalBody(status: status));
      await open(tester);
      expect(find.text('Proposal'), findsOneWidget);
      expect(find.text('Sleep'), findsOneWidget);
      expect(api.paths, isNot(contains(path)));

      await tapText(tester, button);

      expect(api.paths, contains(path));
      expect(find.text(outcome), findsOneWidget);
      expect(find.text(button), findsNothing);
    });
  }

  testWidgets('without connection it says Kairos needs one (AC-14)', (
    tester,
  ) async {
    api.offline = true;
    await open(tester);
    expect(find.textContaining('Kairos needs a connection'), findsOneWidget);

    api.offline = false;
    await tapText(tester, 'Try again');

    expect(find.textContaining('Kairos needs a connection'), findsNothing);
  });

  testWidgets('a message that failed stays in the box', (tester) async {
    await open(tester);
    api.offline = true;

    await send(tester, 'How?');
    await tester.pumpAndSettle();

    expect(find.textContaining('Kairos needs a connection'), findsOneWidget);
    expect(find.text('How?'), findsOneWidget);
  });
}
