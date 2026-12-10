/// Drives every method of the client against a running API, so that its answers
/// are parsed by the models of the app. Skipped without an API.
///
/// Use a disposable database and the fake providers (see `e2e/smoke.sh` of the
/// main repo), then:
///
///     flutter test test/core/api/live_contract_test.dart \
///       --dart-define=API_BASE_URL=http://127.0.0.1:18080/api/v1 \
///       --dart-define=API_LOG=path/to/api.log
///
/// `API_LOG` is the output of an API started with `AUTH_DEV_MAILER=true`; the
/// email code flows are skipped without it.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lifecoach/core/api/api.dart';
import 'package:lifecoach/features/record/record_draft.dart';

const _baseUrl = String.fromEnvironment('API_BASE_URL');
const _logPath = String.fromEnvironment('API_LOG');
const _consents = Consents(terms: true, privacy: true);

/// Different on every run, so the limits per email and device do not add up.
final _run = DateTime.now().microsecondsSinceEpoch;

void main() {
  late http.Client connection;
  late TokenStore tokens;
  late ApiClient api;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    connection = http.Client();
    tokens = TokenStore();
    api = ApiClient(
      baseUrl: Uri.parse(_baseUrl),
      tokens: tokens,
      http: connection,
      deviceId: () async => 'live-$_run',
      languageCode: 'es',
      timeZone: () async => 'Europe/Madrid',
    );
  });

  tearDown(() => connection.close());

  Future<void> startAsGuest() async {
    final guest = await api.startGuest();
    expect(guest.expiresAt.isAfter(DateTime.now()), isTrue);
    await tokens.write(guest.token, guestExpiresAt: guest.expiresAt);
  }

  test('a guest goes through the whole app', () async {
    await startAsGuest();

    final settings = await api.getSettings();
    expect(settings.coach.keys, contains('intervention'));
    final changed = await api.updateSettings(
      theme: 'dark',
      language: 'en',
      textScale: 1.3,
      defaultDepth: 'functional',
      coach: {'inference': 2},
    );
    expect(changed.theme, 'dark');
    expect(changed.language, 'en');
    expect(changed.textScale, 1.3);
    expect(changed.defaultDepth, 'functional');
    expect(changed.coach['inference'], 2);

    final emptyHome = await api.home();
    expect(emptyHome.empty, isTrue);

    final areas = await api.listAreas();
    final exercise = areas.firstWhere((area) => area.slug == 'exercise');
    final custom = await api.createArea(
      name: 'Música',
      icon: 'music',
      aspiration: 'Tocar cada día',
    );
    expect(custom.name, 'Música');
    expect(custom.aspiration, 'Tocar cada día');
    final bare = await api.createArea(name: 'Lectura', icon: 'book');
    expect(bare.aspiration, isNull);
    final followed = await api.updateArea(
      exercise.id,
      active: true,
      priorityRank: 1,
    );
    expect(followed.priorityRank, 1);
    final unranked = await api.updateArea(exercise.id, priorityRank: 0);
    expect(unranked.priorityRank, isNull);

    final catalog = await api.listMetrics();
    expect(catalog, isNotEmpty);
    final metric = (await api.listMetrics(areaId: exercise.id)).first;
    final activated = await api.activateMetric(metric.id, active: true);
    expect(activated.active, isTrue);
    final goal = await api.createGoal(
      title: 'Moverme',
      kind: GoalKind.recurring,
      target: GoalTarget(
        metricId: metric.id,
        value: 90,
        period: GoalPeriod.week,
      ),
    );
    expect(goal.progress.single.current, isNull);
    final plain = await api.createGoal(
      title: 'Aprender',
      kind: GoalKind.oneOff,
    );
    expect(plain.progress, isEmpty);

    final now = DateTime.now();
    final manual = await api.createRecord(
      NewRecord(
        areaId: exercise.id,
        source: 'manual',
        value: 30,
        unit: 'min',
        knowledgeState: 'confirmed',
        occurredStart: now,
        occurredEnd: now.add(const Duration(minutes: 30)),
        payload: {'activity': 'correr'},
      ),
    );
    expect(manual.value, 30);
    expect(manual.payload, {'activity': 'correr'});
    await api.createRecord(
      NewRecord(
        areaId: custom.id,
        source: 'manual',
        knowledgeState: 'unknown',
        occurredStart: now,
      ),
    );

    // The way the correction screen builds its record.
    final history = await api.getRecord(manual.id);
    final draft = RecordDraft(
      areaId: history.record.areaId,
      unit: history.record.unit,
      start: history.record.occurredStart,
      end: history.record.occurredEnd,
      originalValue: history.record.value,
      originalState: history.record.knowledgeState,
      sourceSpan: history.record.sourceSpan,
      payload: history.record.payload,
    )..value.text = '45';
    addTearDown(draft.dispose);
    final corrected = await api.correctRecord(
      manual.id,
      draft.toRecord(source: 'manual', isNew: false),
      reason: 'me equivoqué',
    );
    expect(corrected.version, 2);
    expect(corrected.value, 45);
    final versions = (await api.getRecord(manual.id)).versions;
    expect([for (final version in versions) version.version], [2, 1]);

    // The audio as the voice screen sends it, then what it saves from it.
    final transcript = await api.transcribe(_silentM4a(seconds: 2));
    expect(transcript.text, isNotEmpty);
    final interpretation = await api.interpret(transcript.text);
    expect(interpretation.events, hasLength(2));
    for (final event in interpretation.events) {
      final proposed = RecordDraft.proposed(event);
      addTearDown(proposed.dispose);
      final request = proposed.toRecord(
        source: 'voice',
        provenance: 'inferred_confirmed',
        sttEngine: transcript.sttEngine,
      );
      final saved = await api.createRecord(request);
      final retried = await api.createRecord(request);
      expect(retried.id, saved.id);
      expect(saved.sourceSpan, event.sourceSpan);
    }
    final unsure = await api.interpret('Hoy fui al gimnasio');
    expect(unsure.events.single.value, isNull);
    expect(unsure.question, isNotNull);

    final detail = await api.getMetric(metric.id);
    expect(detail.records, isNotEmpty);
    final series = await api.metricProgress(metric.id, days: 7);
    expect(series.days, hasLength(7));
    expect(series.days.last.value, isNotNull);
    expect((await api.metricProgress(metric.id)).days, hasLength(28));
    expect(
      (await api.areaTrends()).map((trend) => trend.areaId),
      contains(exercise.id),
    );
    final goals = await api.listGoals();
    expect(
      goals.firstWhere((item) => item.id == goal.id).progress.single.current,
      isNotNull,
    );

    for (final level in DetailLevel.values) {
      final area = await api.areaDetail(exercise.id, level: level);
      expect(area.area.id, exercise.id);
      expect(area.metrics, isNotEmpty);
      expect(
        area.metrics.first.days.isEmpty,
        level == DetailLevel.essential,
        reason: level.name,
      );
      expect(
        area.records.isNotEmpty,
        level == DetailLevel.analytical,
        reason: level.name,
      );
      expect(
        area.metrics.first.formula != null,
        level == DetailLevel.analytical,
        reason: level.name,
      );
      await api.areaDetail(custom.id, level: level);
    }

    final home = await api.home();
    expect(home.empty, isFalse);
    expect(home.observation, isNotNull);
    expect(home.areas, isNotEmpty);
    final smaller = await api.swapNudge(home.nudge!.id);
    expect(smaller.id, isNot(home.nudge!.id));
    expect(smaller.status, 'open');
    expect((await api.completeNudge(smaller.id)).status, 'done');
    expect((await api.home()).nudge!.status, 'done');

    final observed = await api.explainInsight(home.observation!.insightId);
    expect(observed.metrics, isNotEmpty);
    expect(observed.records, isNotEmpty);
    final exchange = await api.sendCoachMessage(
      '¿Cómo voy esta semana?',
      channel: 'voice',
      sttEngine: 'device', // what the on-device recognizer sends
    );
    expect(exchange.reply.role, 'coach');
    await api.explainInsight(exchange.reply.insightId!);

    for (final accept in [false, true]) {
      final asked = await api.sendCoachMessage('¿Qué áreas sigo?');
      final proposal = asked.reply.proposal!;
      expect(proposal.status, 'pending');
      expect(proposal.changes, isNotEmpty);
      final answered = await api.answerProposal(proposal.id, accept: accept);
      expect(answered.status, accept ? 'accepted' : 'rejected');
    }
    final onboarding = await api.sendCoachMessage(
      'Quiero dormir mejor',
      channel: 'onboarding',
    );
    expect(onboarding.message.role, 'user');
    final messages = await api.coachMessages();
    expect(messages, hasLength(8));
    expect(messages.where((message) => message.proposal != null), hasLength(2));

    final inbox = await api.listNotifications();
    expect(inbox.items, isNotEmpty);
    expect(inbox.unread, inbox.items.length);
    await api.readNotification(inbox.items.first.id);
    expect((await api.listNotifications()).unread, inbox.unread - 1);
    await api.readAllNotifications();
    expect((await api.listNotifications()).unread, 0);

    var invalidToken = false;
    api.onInvalidToken = () => invalidToken = true;
    await api.logout();
    await expectLater(
      api.listAreas(),
      throwsA(
        isA<ApiException>()
            .having((error) => error.status, 'status', 401)
            .having((error) => error.code, 'code', 'invalid_token'),
      ),
    );
    expect(invalidToken, isTrue);
  }, skip: _baseUrl.isEmpty ? 'API_BASE_URL is not set' : false);

  test(
    'an email code signs in and saves the progress of a guest',
    () async {
      Future<(CodeChallenge, String)> requestCode(String email) async {
        final sent = _codes().length;
        final challenge = await api.requestEmailCode(email, _consents);
        final codes = await _codesAfter(sent);
        expect(codes.last.length, challenge.codeLength);
        return (challenge, codes.last);
      }

      final email = 'live-$_run@example.com';
      final (challenge, code) = await requestCode(email);
      await expectLater(
        api.verifyEmailCode(
          email: email,
          challengeId: challenge.challengeId,
          code: code == '000000' ? '111111' : '000000',
          consents: _consents,
        ),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'invalid_code'),
        ),
      );
      final session = await api.verifyEmailCode(
        email: email,
        challengeId: challenge.challengeId,
        code: code,
        consents: _consents,
      );
      expect(session.created, isTrue);
      expect(session.isGuest, isFalse);
      await tokens.write(session.token);
      await api.listAreas();
      await api.logout();
      await tokens.delete();

      await startAsGuest();
      final guestEmail = 'guest-$_run@example.com';
      final (saving, savingCode) = await requestCode(guestEmail);
      await api.saveGuestProgress(
        email: guestEmail,
        challengeId: saving.challengeId,
        code: savingCode,
        consents: _consents,
      );
      await api.listAreas();
      await api.logout();
    },
    skip: _baseUrl.isEmpty || _logPath.isEmpty
        ? 'API_BASE_URL and API_LOG are not set'
        : false,
  );
}

/// The codes the development mailer has printed, oldest first.
List<String> _codes() => [
  for (final match in RegExp(r'DEV MAILER login code: (\d+)').allMatches(
    const Utf8Decoder(allowMalformed: true)
        .convert(File(_logPath).readAsBytesSync()),
  ))
    match[1]!,
];

/// The log is written by another process, so a new code may take a moment.
Future<List<String>> _codesAfter(int count) async {
  for (var attempt = 0; attempt < 50; attempt++) {
    final codes = _codes();
    if (codes.length > count) return codes;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  fail('the API printed no code in $_logPath');
}

/// The smallest m4a the API takes: it only reads how long it lasts.
Uint8List _silentM4a({required int seconds}) {
  List<int> uint32(int value) =>
      (ByteData(4)..setUint32(0, value)).buffer.asUint8List();
  List<int> box(String name, List<int> content) => [
    ...uint32(8 + content.length),
    ...ascii.encode(name),
    ...content,
  ];
  // Version and flags, creation, modification, timescale and duration.
  final header = [
    ...List.filled(12, 0),
    ...uint32(1000),
    ...uint32(seconds * 1000),
  ];
  return Uint8List.fromList([
    ...box('ftyp', [...ascii.encode('M4A '), 0, 0, 0, 0]),
    ...box('moov', box('mvhd', header)),
  ]);
}
