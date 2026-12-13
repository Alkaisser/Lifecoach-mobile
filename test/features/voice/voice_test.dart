import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecoach/features/voice/device_stt.dart';
import 'package:lifecoach/features/voice/mic_recorder.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/fake_api.dart';
import '../record/record_test.dart';
import 'fake_capture.dart';

void main() {
  late FakeApi api;
  late FakeCapture<Uint8List> mic;

  setUp(() {
    api = recordApi();
    api.replies['/voice/transcribe'] = (
      200,
      {
        'transcript': 'I studied two hours',
        'language': 'en',
        'stt_engine': 'local_whisper',
        'duration_seconds': 3,
      },
    );
    mic = FakeCapture(Uint8List.fromList([1, 2, 3]));
  });

  Future<void> open(
    WidgetTester tester, {
    List<Override> overrides = const [],
  }) async {
    await pumpApp(
      tester,
      api,
      stored: {'session_token': 't'},
      overrides: [
        micRecorderProvider.overrideWithValue(() => mic),
        ...overrides,
      ],
    );
    await tester.tap(find.byKey(const ValueKey('record-plus')));
    await tester.pumpAndSettle();
    await tapMode(tester, 'Voice');
  }

  testWidgets('what is said goes through the same review (AC-15, AC-16)', (
    tester,
  ) async {
    await open(tester);
    await tapText(tester, 'Speak');
    expect(find.text('Listening…'), findsOneWidget);
    await tapText(tester, 'Stop');

    expect(find.text('I studied two hours'), findsOneWidget);
    expect(api.paths, containsAll(['/voice/transcribe', '/records/interpret']));
    expect(mic.disposed, isTrue);
    await tapSave(tester);

    for (final body in savedBodies(api)) {
      expect(body, containsPair('source', 'voice'));
      expect(body, containsPair('stt_engine', 'local_whisper'));
      expect(body, containsPair('provenance', 'inferred_confirmed'));
    }
    expect(savedBodies(api), hasLength(2));
  });

  testWidgets('recording stops by itself before the limit', (tester) async {
    await open(tester);
    await tapText(tester, 'Speak');
    await tester.pump(const Duration(seconds: 60));
    await tester.pumpAndSettle();

    expect(mic.stops, 1);
    expect(api.paths, contains('/voice/transcribe'));
  });

  testWidgets('a failed transcription can be retried or typed (AC-18)', (
    tester,
  ) async {
    api.fail('/voice/transcribe', 503, 'provider_unavailable');
    await open(tester);
    await tapText(tester, 'Speak');
    await tapText(tester, 'Stop');

    expect(find.textContaining('not available'), findsOneWidget);
    expect(find.byKey(const ValueKey('phrase')), findsOneWidget);

    api.replies['/voice/transcribe'] = (
      200,
      {'transcript': 'I slept', 'language': 'en', 'stt_engine': 'openai'},
    );
    await tapText(tester, 'Try again');

    expect(find.text('I slept'), findsOneWidget);
    expect(mic.stops, 1, reason: 'the same audio is sent again');
  });

  testWidgets('the phone can transcribe by itself (AC-17)', (tester) async {
    final phone = FakeCapture('I slept eight hours');
    await open(
      tester,
      overrides: [deviceSttProvider.overrideWithValue(() => phone)],
    );
    await tapText(tester, "Use the phone's speech recognition");
    await tapText(tester, 'Speak');
    await tapText(tester, 'Stop');
    await tapSave(tester);

    expect(api.paths, isNot(contains('/voice/transcribe')));
    expect(api.body('/records/interpret')['text'], 'I slept eight hours');
    expect(savedBodies(api).first, containsPair('source', 'voice'));
    expect(savedBodies(api).first, containsPair('stt_engine', 'device'));
    expect(mic.stops, 0);
    expect(await storage.read(key: 'device_stt'), 'true');
  });

  testWidgets('without microphone permission it says so', (tester) async {
    mic = FakeCapture(null, allowed: false);
    await open(tester);
    await tapText(tester, 'Speak');

    expect(find.textContaining('microphone'), findsOneWidget);
    expect(find.text('Listening…'), findsNothing);
  });
}
