import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifecoach/features/voice/mic_recorder.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/fake_api.dart';
import '../voice/fake_capture.dart';
import 'coach_replies.dart';

void main() {
  late FakeApi api;

  setUp(() {
    api = FakeApi();
    api.replies['GET /coach/messages'] = (200, {'messages': <Object?>[]});
    api.replies['/voice/transcribe'] = (
      200,
      {'transcript': 'I slept badly', 'stt_engine': 'local_whisper'},
    );
    api.replies['POST /coach/messages'] = exchange(
      'You slept 5 h',
      asked: 'I slept badly',
    );
  });

  Future<void> speak(WidgetTester tester) async {
    await pumpApp(
      tester,
      api,
      stored: {'session_token': 't'},
      overrides: [
        micRecorderProvider.overrideWithValue(
          () => FakeCapture(Uint8List.fromList([1])),
        ),
      ],
    );
    await tapText(tester, 'Coach');
    await tester.tap(find.byTooltip('Voice mode'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Speak');
    expect(find.text('Listening…'), findsOneWidget);
    expect(find.byKey(const ValueKey('orb')), findsOneWidget);
    await tapText(tester, 'Stop');
  }

  testWidgets('what is said is answered in text and stays in the chat '
      '(AC-15)', (tester) async {
    await speak(tester);

    final body = api.body('/coach/messages');
    expect(body['channel'], 'voice');
    expect(body['stt_engine'], 'local_whisper');
    expect(find.text('I slept badly'), findsOneWidget);
    expect(find.text('You slept 5 h'), findsOneWidget);

    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();

    expect(screen('/coach'), findsOneWidget);
    expect(find.text('I slept badly'), findsOneWidget);
    expect(find.text('You slept 5 h'), findsOneWidget);
  });

  testWidgets('a reply that failed can be asked again', (tester) async {
    final reply = api.replies['POST /coach/messages']!;
    api.fail('POST /coach/messages', 503, 'provider_unavailable');
    await speak(tester);
    expect(find.text('I slept badly'), findsOneWidget);
    expect(find.textContaining('not available'), findsOneWidget);

    api.replies['POST /coach/messages'] = reply;
    await tapText(tester, 'Try again');

    expect(find.text('You slept 5 h'), findsOneWidget);
  });
}
