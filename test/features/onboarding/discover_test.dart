import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/fake_api.dart';
import '../coach/coach_replies.dart';

void main() {
  late FakeApi api;

  setUp(() {
    api = FakeApi();
    api.replies['POST /coach/messages'] = exchange(
      'Sleep and studies could help you rest and learn.',
      label: 'proposal',
      proposal: proposalBody(areas: ['Sleep', 'Studies']),
    );
    api.replies['/proposals/p1/accept'] = (
      200,
      proposalBody(areas: ['Sleep', 'Studies'], status: 'accepted'),
    );
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, api);
    await tapText(tester, 'Try without an account');
    await tapText(tester, "Let's find out together");
  }

  Future<void> answer(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tapText(tester, 'Continue');
  }

  testWidgets('two answers get a proposal that waits for a yes (AC-7)', (
    tester,
  ) async {
    await open(tester);
    await tapText(tester, 'Have more energy');
    await tapText(tester, 'Continue');
    await answer(tester, 'Long work days');

    final body = api.body('/coach/messages');
    expect(body['channel'], 'onboarding');
    expect(body['text'], contains('Have more energy'));
    expect(body['text'], contains('Long work days'));
    expect(find.textContaining('could help you'), findsOneWidget);
    expect(find.text('Studies'), findsOneWidget);
    expect(api.paths, isNot(contains('/proposals/p1/accept')));

    await tapText(tester, 'Follow these areas');

    expect(api.paths, contains('/proposals/p1/accept'));
    expect(screen('/onboarding/depth'), findsOneWidget);
  });

  testWidgets('every step can go back to choosing by hand (AC-8)', (
    tester,
  ) async {
    await open(tester);
    await tapText(tester, "I'd rather choose");
    expect(screen('/onboarding/areas'), findsOneWidget);

    await tapText(tester, "Let's find out together");
    await answer(tester, 'Rest');
    await answer(tester, 'Work');
    await tapText(tester, "I'd rather choose");

    expect(screen('/onboarding/areas'), findsOneWidget);
    expect(api.paths, isNot(contains('/proposals/p1/accept')));
  });

  testWidgets('a failed proposal can be asked again', (tester) async {
    final reply = api.replies['POST /coach/messages']!;
    api.fail('POST /coach/messages', 503, 'provider_unavailable');
    await open(tester);
    await answer(tester, 'Rest');
    await answer(tester, 'Work');
    expect(find.textContaining('not available'), findsOneWidget);

    api.replies['POST /coach/messages'] = reply;
    await tapText(tester, 'Try again');

    expect(find.text('Follow these areas'), findsOneWidget);
  });
}
