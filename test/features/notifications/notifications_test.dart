import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/fake_api.dart';

Map<String, Object?> notification(
  String id,
  String text, {
  String kind = 'insight',
  bool read = false,
}) => {
  'id': id,
  'kind': kind,
  'text': text,
  'ref_id': 'ref-$id',
  'read': read,
  'created_at': '2026-12-10T12:00:00Z',
};

void main() {
  late FakeApi api;

  setUp(() {
    api = FakeApi();
    api.replies['GET /notifications'] = (
      200,
      {
        'unread': 2,
        'notifications': [
          notification('n1', 'You sleep less'),
          notification('n2', 'Walk a little', kind: 'nudge'),
        ],
      },
    );
    api.replies['/notifications/n2/read'] = (204, null);
    api.replies['/notifications/read-all'] = (204, null);
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
  }

  Finder badge(String count) =>
      find.descendant(of: find.byType(Badge), matching: find.text(count));

  testWidgets('Home counts the unread ones and lists them (AC-42)', (
    tester,
  ) async {
    await pumpApp(tester, api, stored: {'session_token': 't'});
    expect(badge('2'), findsOneWidget);

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();

    expect(find.text('You sleep less'), findsOneWidget);
    expect(find.text('Walk a little'), findsOneWidget);
  });

  testWidgets('opening one marks it as read', (tester) async {
    await open(tester);

    await tapText(tester, 'Walk a little');

    expect(api.paths, contains('/notifications/n2/read'));
    expect(screen('/home'), findsOneWidget);
  });

  testWidgets('all can be marked as read, which clears the badge', (
    tester,
  ) async {
    await open(tester);
    api.replies['GET /notifications'] = (
      200,
      {
        'unread': 0,
        'notifications': [notification('n1', 'You sleep less', read: true)],
      },
    );

    await tapText(tester, 'Mark all as read');
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();

    expect(api.paths, contains('/notifications/read-all'));
    expect(badge('2'), findsNothing);
  });
}
