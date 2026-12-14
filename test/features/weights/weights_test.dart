import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/fake_api.dart';
import '../profile/settings_reply.dart';

Map<String, Object?> area(String id, String name, int weight, double share) => {
  'area_id': id,
  'name': name,
  'weight': weight,
  'share': share,
};

void main() {
  late FakeApi api;

  setUp(() {
    api = FakeApi();
    api.replies['/me/settings'] = settingsReply();
    api.replies['GET /weights'] = (
      200,
      {
        'weights': [area('a1', 'Sleep', 5, 0.5), area('a2', 'Studies', 5, 0.5)],
        'versions': <Object?>[],
      },
    );
    api.replies['PUT /weights'] = api.replies['GET /weights']!;
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Profile');
    await tapText(tester, 'Weighting of overall progress');
  }

  testWidgets('shows each area with its normalized share (AC-34)', (
    tester,
  ) async {
    await open(tester);

    expect(find.textContaining('Sleep · '), findsOneWidget);
    expect(find.textContaining('counts 50 %'), findsNWidgets(2));
    expect(find.byType(Slider), findsNWidgets(2));
  });

  testWidgets('saves a new version that starts today (AC-35)', (tester) async {
    await open(tester);

    await tester.drag(
      find.byKey(const ValueKey('weight-a1')),
      const Offset(400, 0),
    );
    await tester.pump();
    expect(
      find.textContaining('counts 67 %'),
      findsOneWidget,
    ); // moved to the maximum: 10 of 15
    await tapText(tester, 'Save changes');

    final body = api.body('/weights');
    expect(body['mode'], 'from_today');
    expect(body.containsKey('from'), isFalse);
    expect((body['weights']! as List<Object?>).length, 2);
  });

  testWidgets('recalculating needs a date before it can be saved', (
    tester,
  ) async {
    await open(tester);

    await tapText(tester, 'Recalculate from a date');
    expect(find.text('Pick a date'), findsOneWidget);
    final save = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(save.onPressed, isNull);
    expect(find.textContaining('Your records do not change'), findsOneWidget);
  });
}
