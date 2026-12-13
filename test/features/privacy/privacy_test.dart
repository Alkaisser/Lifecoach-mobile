import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/fake_api.dart';
import '../profile/settings_reply.dart';

void main() {
  late FakeApi api;
  bool sent(String method, String path) =>
      api.requests.any((r) => r.method == method && r.url.path.endsWith(path));

  setUp(() {
    api = FakeApi();
    api.replies['/me/settings'] = settingsReply();
    api.replies['GET /privacy/deletion'] = (
      200,
      {'pending': false, 'requested_at': null, 'execute_after': null},
    );
    api.replies['POST /privacy/export'] = (200, {'records': <Object?>[]});
    api.replies['PUT /privacy/deletion'] = (
      200,
      {
        'pending': true,
        'requested_at': '2026-12-10T12:00:00Z',
        'execute_after': '2027-01-09T12:00:00Z',
      },
    );
    api.replies['DELETE /privacy/deletion'] = (204, null);
  });

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(ValueKey(key)));
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, api, stored: {'session_token': 't'});
    await tapText(tester, 'Profile');
    await tapText(tester, 'Your data and privacy');
  }

  testWidgets('exports the data (AC-40)', (tester) async {
    var copied = '';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await open(tester);
    await tap(tester, 'privacy-export');
    expect(copied, contains('records'));

    expect(sent('POST', '/privacy/export'), isTrue);
    expect(find.text('Copied to the clipboard.'), findsOneWidget);
  });

  testWidgets('asks the deletion after confirming and can cancel it (AC-41)', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'privacy-delete');
    expect(sent('PUT', '/privacy/deletion'), isFalse);
    // After asking, the screen reads the pending deletion.
    api.replies['GET /privacy/deletion'] =
        api.replies['PUT /privacy/deletion']!;
    await tapText(tester, 'Delete');
    expect(sent('PUT', '/privacy/deletion'), isTrue);
    expect(
      find.textContaining('Your account will be deleted on'),
      findsOneWidget,
    );

    api.replies['GET /privacy/deletion'] = (
      200,
      {'pending': false, 'requested_at': null, 'execute_after': null},
    );
    await tapText(tester, 'Cancel the deletion');
    expect(sent('DELETE', '/privacy/deletion'), isTrue);
    expect(find.text('Delete my account'), findsWidgets);
  });

  testWidgets('asks to sign in again when the session is old', (tester) async {
    api.replies['POST /privacy/export'] = (
      403,
      {
        'status': 403,
        'code': 'reauth_required',
        'message_key': 'errors.reauth_required',
      },
    );
    await open(tester);
    await tap(tester, 'privacy-export');

    expect(find.textContaining('sign in again'), findsOneWidget);
  });
}
