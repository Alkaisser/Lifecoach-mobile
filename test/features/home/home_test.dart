import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_api.dart';

Map<String, Object?> nudge(String id, String text, {String status = 'open'}) =>
    {
      'id': id,
      'text': text,
      'minutes': 10,
      'area_id': null,
      'status': status,
      'done_at': null,
    };

(int, Object?) home({Map<String, Object?>? nudge}) => (
  200,
  {
    'empty': false,
    'observation': {
      'insight_id': 'i1',
      'label': 'hypothesis',
      'text': 'You may sleep better after training.',
      'confidence': 0.4,
    },
    'nudge': nudge,
    'areas': [
      trend('a1', 'Sleep', 'up'),
      trend('a2', 'Studies', 'not_enough_data'),
    ],
  },
);

Map<String, Object?> trend(String id, String name, String direction) => {
  'area_id': id,
  'slug': id,
  'name': name,
  'icon': id,
  'priority_rank': null,
  'trend': direction,
  'days_with_data': 3,
};

void main() {
  late FakeApi api;

  setUp(() {
    api = FakeApi();
    api.replies['/home'] = home(nudge: nudge('n1', 'Walk for a while'));
  });

  Future<void> open(WidgetTester tester) =>
      pumpApp(tester, api, stored: {'session_token': 't'});

  testWidgets('shows one observation, a nudge and trends in words (AC-10)', (
    tester,
  ) async {
    await open(tester);

    expect(find.textContaining('Good '), findsOneWidget);
    expect(find.text('Hypothesis'), findsOneWidget);
    expect(find.text('You may sleep better after training.'), findsOneWidget);
    expect(find.text('Walk for a while'), findsOneWidget);
    expect(find.text('Going up'), findsOneWidget);
    expect(find.text('Not enough data yet'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
    final home = api.requests.singleWhere((r) => r.url.path.endsWith('/home'));
    expect(home.url.query, 'tz=America%2FLima');
  });

  testWidgets('shows the pet and why it looks that way (AC-36, AC-37)', (
    tester,
  ) async {
    api.replies['/pet'] = (
      200,
      {
        'mood': 'content',
        'energy': 'good',
        'effects': [
          {
            'area_slug': 'sleep',
            'area_name': 'Sleep',
            'signal': 'up',
            'effect': 'glow',
          },
          {
            'area_slug': 'studies',
            'area_name': 'Studies',
            'signal': 'no_data',
            'effect': 'waiting',
          },
        ],
      },
    );
    await open(tester);

    expect(find.text('Your pet is content'), findsOneWidget);
    await tapText(tester, 'Why does it look like this?');
    expect(find.text('Going up · gives it a glow'), findsOneWidget);
    expect(find.textContaining('waiting for data'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('Home works when the pet cannot be loaded', (tester) async {
    await open(tester);

    expect(find.textContaining('Your pet'), findsNothing);
    expect(find.text('Walk for a while'), findsOneWidget);
  });

  testWidgets('without records it invites to add one (AC-11)', (tester) async {
    api.replies['/home'] = (200, {'empty': true, 'areas': <Object?>[]});
    await open(tester);

    expect(find.textContaining('Nothing recorded yet'), findsOneWidget);
    await tapText(tester, 'Add my first record');
    expect(screen('/record'), findsOneWidget);
  });

  testWidgets('a guest is asked to link an account, even when empty', (
    tester,
  ) async {
    api.replies['/home'] = (200, {'empty': true, 'areas': <Object?>[]});
    await pumpApp(
      tester,
      api,
      stored: {
        'session_token': 't',
        'guest_expires_at': DateTime.now()
            .add(const Duration(days: 10))
            .toIso8601String(),
      },
    );

    expect(find.textContaining('30 days without opening'), findsOneWidget);
    await tapText(tester, 'Link my email');
    expect(screen('/save-progress'), findsOneWidget);
  });

  testWidgets('with an account nothing asks to link it', (tester) async {
    await open(tester);

    expect(find.text('Link my email'), findsNothing);
  });

  testWidgets('a nudge can be marked as done (AC-12)', (tester) async {
    api.replies['/nudges/n1/done'] = (
      200,
      nudge('n1', 'Walk for a while', status: 'done'),
    );
    await open(tester);
    api.replies['/home'] = home(
      nudge: nudge('n1', 'Walk for a while', status: 'done'),
    );
    await tapText(tester, 'Done');

    expect(api.paths, contains('/nudges/n1/done'));
    expect(find.text('Done today. Well done.'), findsOneWidget);
    expect(find.text('It does not fit'), findsNothing);
  });

  testWidgets('a nudge that does not fit gets a smaller one (AC-12)', (
    tester,
  ) async {
    api.replies['/nudges/n1/swap'] = (200, nudge('n2', 'Stand up once'));
    await open(tester);
    api.replies['/home'] = home(nudge: nudge('n2', 'Stand up once'));
    await tapText(tester, 'It does not fit');

    expect(api.paths, contains('/nudges/n1/swap'));
    expect(find.text('Stand up once'), findsOneWidget);
  });
}
