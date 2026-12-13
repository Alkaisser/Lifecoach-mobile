typedef Json = Map<String, Object?>;

DateTime? _time(Object? value) =>
    value == null ? null : DateTime.parse(value as String);

List<T> _items<T>(Object? items, T Function(Json json) fromJson) => [
  for (final item in items as List<Object?>? ?? const [])
    fromJson(item! as Json),
];

class Consents {
  const Consents({
    required this.terms,
    required this.privacy,
    this.news = false,
  });

  final bool terms;
  final bool privacy;
  final bool news;

  Json toJson() => {'terms': terms, 'privacy': privacy, 'news': news};
}

class CodeChallenge {
  CodeChallenge.fromJson(Json json)
    : challengeId = json['challenge_id']! as String,
      codeLength = json['code_length']! as int,
      resendAfter = Duration(seconds: json['resend_after_seconds']! as int),
      expiresIn = Duration(seconds: json['expires_in_seconds']! as int);

  final String challengeId;
  final int codeLength;
  final Duration resendAfter;
  final Duration expiresIn;
}

class Session {
  Session.fromJson(Json json)
    : token = json['token']! as String,
      isGuest = json['is_guest']! as bool,
      created = json['created']! as bool;

  final String token;
  final bool isGuest;
  final bool created;
}

class GuestSession {
  GuestSession.fromJson(Json json)
    : token = json['token']! as String,
      expiresAt = DateTime.parse(json['guest_expires_at']! as String);

  final String token;

  /// End of the guest period, not of the session.
  final DateTime expiresAt;
}

class Area {
  Area.fromJson(Json json)
    : id = json['id']! as String,
      name = json['name']! as String,
      icon = json['icon']! as String,
      slug = json['slug']! as String,
      aspiration = json['aspiration'] as String?,
      active = json['active']! as bool,
      priorityRank = json['priority_rank'] as int?;

  final String id;
  final String name;
  final String icon;

  /// Defines the record type of the area.
  final String slug;
  final String? aspiration;

  /// The user follows this area.
  final bool active;
  final int? priorityRank;
}

class Metric {
  Metric.fromJson(Json json)
    : id = json['id']! as String,
      areaId = json['area_id']! as String,
      name = json['name']! as String,
      description = json['description']! as String,
      unit = json['unit']! as String,
      aggregation = json['aggregation']! as String,
      recordType = json['record_type']! as String,
      active = json['active']! as bool,
      config = json['config']! as Json,
      formula = Formula.fromJson(json['formula']! as Json);

  final String id;
  final String areaId;
  final String name;
  final String description;
  final String unit;
  final String aggregation;
  final String recordType;
  final bool active;
  final Json config;
  final Formula formula;
}

class Formula {
  Formula.fromJson(Json json)
    : version = json['version']! as int,
      expression = json['expression']! as String;

  final int version;
  final String expression;
}

class MetricDetail {
  MetricDetail.fromJson(Json json)
    : metric = Metric.fromJson(json),
      records = [
        for (final record in json['records']! as List<Object?>)
          Record.fromJson(record! as Json),
      ];

  final Metric metric;

  /// The latest records that feed the metric.
  final List<Record> records;
}

class Record {
  Record.fromJson(Json json)
    : id = json['id']! as String,
      version = json['version']! as int,
      areaId = json['area_id']! as String,
      localDate = json['local_date'] as String?,
      occurredStart = _time(json['occurred_start']),
      occurredEnd = _time(json['occurred_end']),
      value = (json['value'] as num?)?.toDouble(),
      unit = json['unit'] as String?,
      knowledgeState = json['knowledge_state']! as String,
      payload = json['payload'] as Json?,
      sourceSpan = json['source_span'] as String?;

  final String id;
  final int version;
  final String areaId;

  /// `yyyy-mm-dd`, null when the moment is unknown.
  final String? localDate;

  final DateTime? occurredStart;
  final DateTime? occurredEnd;

  /// Null is unknown, never zero.
  final double? value;
  final String? unit;
  final String knowledgeState;

  /// Details that depend on the record type.
  final Json? payload;

  /// The words the record was taken from.
  final String? sourceSpan;
}

/// A record or the correction of one. The client adds the time zone.
class NewRecord {
  const NewRecord({
    required this.areaId,
    required this.source,
    this.value,
    this.unit,
    this.knowledgeState,
    this.occurredStart,
    this.occurredEnd,
    this.clientRecordId,
    this.provenance,
    this.sttEngine,
    this.sourceSpan,
    this.payload,
  });

  final String areaId;

  /// `text`, `voice` or `manual`.
  final String source;
  final double? value;
  final String? unit;
  final String? knowledgeState;
  final DateTime? occurredStart;
  final DateTime? occurredEnd;

  /// `inferred_confirmed` for a confirmed proposal; corrections do not take it.
  final String? provenance;

  /// Only for `voice`.
  final String? sttEngine;
  final String? sourceSpan;
  final Json? payload;

  /// The same one when retrying a creation; corrections do not take it.
  final String? clientRecordId;

  Json toJson() => {
    'area_id': areaId,
    'source': source,
    'value': ?value,
    'unit': ?unit,
    'knowledge_state': ?knowledgeState,
    'occurred_start': ?occurredStart?.toUtc().toIso8601String(),
    'occurred_end': ?occurredEnd?.toUtc().toIso8601String(),
    'client_record_id': ?clientRecordId,
    'provenance': ?provenance,
    'stt_engine': ?sttEngine,
    'source_span': ?sourceSpan,
    'payload': ?payload,
  };
}

class RecordHistory {
  RecordHistory.fromJson(Json json)
    : record = Record.fromJson(json['record']! as Json),
      versions = [
        for (final version in json['versions']! as List<Object?>)
          Record.fromJson(version! as Json),
      ];

  /// The version in force.
  final Record record;

  /// Newest first.
  final List<Record> versions;
}

class MetricSeries {
  MetricSeries.fromJson(Json json)
    : unit = json['unit']! as String,
      days = [
        for (final day in json['days']! as List<Object?>)
          MetricDay.fromJson(day! as Json),
      ];

  final String unit;

  /// Oldest first, ending today.
  final List<MetricDay> days;
}

class MetricDay {
  MetricDay.fromJson(Json json)
    : date = json['date']! as String,
      value = (json['value'] as num?)?.toDouble();

  final String date;

  /// Null is no data, never zero.
  final double? value;
}

class AreaTrend {
  AreaTrend.fromJson(Json json)
    : areaId = json['area_id']! as String,
      name = json['name']! as String,
      icon = json['icon']! as String,
      trend = json['trend']! as String,
      daysWithData = json['days_with_data']! as int;

  final String areaId;
  final String name;
  final String icon;

  /// `up`, `stable`, `down`, `not_enough_data` or `no_data`.
  final String trend;
  final int daysWithData;
}

/// The pet, computed by the backend from the trends of the areas (AC-36).
class Pet {
  Pet.fromJson(Json json)
    : mood = json['mood']! as String,
      energy = json['energy']! as String,
      effects = (json['effects']! as List<Object?>)
          .map((e) => PetEffect.fromJson(e! as Json))
          .toList();

  /// `happy`, `content`, `calm` or `sleepy`.
  final String mood;

  /// `high`, `good`, `calm` or `low`. The pet never dies: `low` is just tired.
  final String energy;
  final List<PetEffect> effects;
}

/// One reason why the pet looks the way it does (AC-37).
class PetEffect {
  PetEffect.fromJson(Json json)
    : areaName = json['area_name']! as String,
      signal = json['signal']! as String,
      effect = json['effect']! as String;

  final String areaName;

  /// The trend of the area: `up`, `stable`, `down`, `not_enough_data` or `no_data`.
  final String signal;

  /// `glow`, `steady`, `rest` or `waiting`.
  final String effect;
}

/// How much an area counts in the overall view (AC-34).
class AreaWeight {
  AreaWeight.fromJson(Json json)
    : areaId = json['area_id']! as String,
      name = json['name']! as String,
      weight = json['weight']! as int,
      share = (json['share']! as num).toDouble();

  final String areaId;
  final String name;

  /// 1 to 10.
  final int weight;

  /// Its weight over the sum of all weights.
  final double share;
}

class Weights {
  Weights.fromJson(Json json)
    : weights = _list(json['weights'], AreaWeight.fromJson),
      versions = (json['versions']! as List<Object?>).length;

  final List<AreaWeight> weights;
  final int versions;

  static List<T> _list<T>(Object? raw, T Function(Json) parse) =>
      (raw! as List<Object?>).map((e) => parse(e! as Json)).toList();
}

/// A deletion of the account that waits for its grace period to end (AC-41).
class Deletion {
  Deletion.fromJson(Json json)
    : pending = json['pending']! as bool,
      executeAfter = json['execute_after'] == null
          ? null
          : DateTime.parse(json['execute_after']! as String);

  final bool pending;
  final DateTime? executeAfter;
}

/// One day of the weighted overall view. [value] and [original] are null without data, never zero.
class OverallDay {
  OverallDay.fromJson(Json json)
    : date = json['date']! as String,
      value = (json['value'] as num?)?.toDouble(),
      original = (json['original'] as num?)?.toDouble();

  final String date;
  final double? value;
  final double? original;
}

enum GoalKind {
  oneOff('one_off'),
  recurring('recurring');

  const GoalKind(this.wire);

  final String wire;
}

enum GoalStatus { active, achieved, maintenance }

enum GoalPeriod { day, week }

/// What a quantified goal wants of a metric.
class GoalTarget {
  const GoalTarget({
    required this.metricId,
    required this.value,
    required this.period,
  });

  final String metricId;
  final double value;
  final GoalPeriod period;

  Json toJson() => {
    'metric_id': metricId,
    'target_value': value,
    'period': period.name,
  };
}

class Goal {
  Goal.fromJson(Json json)
    : id = json['id']! as String,
      title = json['title']! as String,
      status = GoalStatus.values.byName(json['status']! as String),
      progress = [
        for (final item in json['progress'] as List<Object?>? ?? const [])
          GoalProgress.fromJson(item! as Json),
      ];

  final String id;
  final String title;
  final GoalStatus status;

  /// Empty when the goal has no quantified target.
  final List<GoalProgress> progress;
}

class GoalProgress {
  GoalProgress.fromJson(Json json)
    : metricId = json['metric_id']! as String,
      current = (json['current_value'] as num?)?.toDouble(),
      target = (json['target_value']! as num).toDouble(),
      unit = json['unit']! as String;

  final String metricId;

  /// Null without data in the current period.
  final double? current;
  final double target;
  final String unit;
}

/// What the API understood from a phrase, still to be confirmed.
class Interpretation {
  Interpretation.fromJson(Json json)
    : events = _items(json['events'], ProposedEvent.fromJson),
      question = json['clarification_question'] as String?;

  final List<ProposedEvent> events;
  final String? question;
}

class ProposedEvent {
  ProposedEvent.fromJson(Json json)
    : areaId = json['area_id']! as String,
      value = (json['value'] as num?)?.toDouble(),
      unit = json['unit'] as String?,
      knowledgeState = json['knowledge_state']! as String,
      occurredStart = _time(json['occurred_start']),
      occurredEnd = _time(json['occurred_end']),
      sourceSpan = json['source_span'] as String?;

  final String areaId;

  /// Null is unknown, never zero.
  final double? value;
  final String? unit;
  final String knowledgeState;
  final DateTime? occurredStart;
  final DateTime? occurredEnd;
  final String? sourceSpan;
}

class Transcript {
  Transcript.fromJson(Json json)
    : text = json['transcript']! as String,
      sttEngine = json['stt_engine']! as String;

  final String text;
  final String sttEngine;
}

enum DetailLevel { essential, functional, analytical }

class AreaDetail {
  AreaDetail.fromJson(Json json)
    : area = Area.fromJson(json['area']! as Json),
      trend = json['trend']! as String,
      daysWithData = json['days_with_data']! as int,
      metrics = _items(json['metrics'], AreaMetric.fromJson),
      records = _items(json['records'], Record.fromJson);

  final Area area;

  /// `up`, `stable`, `down`, `not_enough_data` or `no_data`.
  final String trend;

  /// Of the last seven.
  final int daysWithData;
  final List<AreaMetric> metrics;

  /// The latest ones, only at the analytical level.
  final List<Record> records;
}

class AreaMetric {
  AreaMetric.fromJson(Json json)
    : id = json['metric_id']! as String,
      name = json['name']! as String,
      unit = json['unit']! as String,
      weekTotal = (json['week_total'] as num?)?.toDouble(),
      days = _items(json['days'], MetricDay.fromJson),
      formula = json['formula'] == null
          ? null
          : Formula.fromJson(json['formula']! as Json);

  final String id;
  final String name;
  final String unit;

  /// Null without data, never zero.
  final double? weekTotal;

  /// Oldest first, ending today; empty at the essential level.
  final List<MetricDay> days;

  /// Only at the analytical level.
  final Formula? formula;
}

class Home {
  Home.fromJson(Json json)
    : empty = json['empty']! as bool,
      observation = json['observation'] == null
          ? null
          : Observation.fromJson(json['observation']! as Json),
      nudge = json['nudge'] == null
          ? null
          : Nudge.fromJson(json['nudge']! as Json),
      areas = _items(json['areas'], AreaTrend.fromJson);

  /// No records yet.
  final bool empty;
  final Observation? observation;
  final Nudge? nudge;
  final List<AreaTrend> areas;
}

class Observation {
  Observation.fromJson(Json json)
    : insightId = json['insight_id']! as String,
      label = json['label']! as String,
      text = json['text']! as String;

  final String insightId;

  /// `observation` or `hypothesis`.
  final String label;
  final String text;
}

class Nudge {
  Nudge.fromJson(Json json)
    : id = json['id']! as String,
      text = json['text']! as String,
      minutes = json['minutes']! as int,
      status = json['status']! as String;

  final String id;
  final String text;
  final int minutes;

  /// `open`, `done` or `swapped`.
  final String status;
}

class CoachMessage {
  CoachMessage.fromJson(Json json)
    : id = json['id']! as String,
      role = json['role']! as String,
      text = json['text']! as String,
      label = json['label'] as String?,
      insightId = json['insight_id'] as String?,
      proposal = json['proposal'] == null
          ? null
          : Proposal.fromJson(json['proposal']! as Json);

  CoachMessage._(CoachMessage from, this.proposal)
    : id = from.id,
      role = from.role,
      text = from.text,
      label = from.label,
      insightId = from.insightId;

  CoachMessage withProposal(Proposal proposal) =>
      CoachMessage._(this, proposal);

  final String id;

  /// `user` or `coach`.
  final String role;
  final String text;
  final String? label;
  final String? insightId;
  final Proposal? proposal;
}

class CoachExchange {
  CoachExchange.fromJson(Json json)
    : message = CoachMessage.fromJson(json['message']! as Json),
      reply = CoachMessage.fromJson(json['reply']! as Json);

  final CoachMessage message;
  final CoachMessage reply;
}

class Proposal {
  Proposal.fromJson(Json json)
    : id = json['id']! as String,
      kind = json['kind']! as String,
      status = json['status']! as String,
      changes = [
        ..._items(json['areas'], _name),
        ..._items(json['metrics'], _name),
        ?(json['goal'] as Json?)?['title'] as String?,
      ];

  static String _name(Json json) => json['name']! as String;

  final String id;
  final String kind;

  /// `pending`, `accepted` or `rejected`.
  final String status;

  /// Names of what accepting it would change.
  final List<String> changes;
}

class Explanation {
  Explanation.fromJson(Json json)
    : label = json['label']! as String,
      text = json['text']! as String,
      associationOnly = json['association_only']! as bool,
      confidence = (json['confidence']! as num).toDouble(),
      periodFrom = (json['period']! as Json)['from']! as String,
      periodTo = (json['period']! as Json)['to']! as String,
      metrics = _items(json['metrics'], EvidenceMetric.fromJson),
      records = _items(json['records'], EvidenceRecord.fromJson);

  final String label;
  final String text;

  /// The evidence shows no cause.
  final bool associationOnly;

  /// From 0 to 1.
  final double confidence;

  /// `yyyy-mm-dd`.
  final String periodFrom;
  final String periodTo;
  final List<EvidenceMetric> metrics;
  final List<EvidenceRecord> records;
}

class EvidenceMetric {
  EvidenceMetric.fromJson(Json json)
    : name = json['name']! as String,
      unit = json['unit']! as String,
      total = (json['total']! as num).toDouble(),
      daysWithData = json['days_with_data']! as int,
      formula = Formula.fromJson({
        'version': json['formula_version'],
        'expression': json['expression'],
      });

  final String name;
  final String unit;
  final double total;
  final int daysWithData;
  final Formula formula;
}

/// A record behind an insight, with where it came from.
class EvidenceRecord {
  EvidenceRecord.fromJson(Json json)
    : areaName = json['area_name']! as String,
      value = (json['value'] as num?)?.toDouble(),
      unit = json['unit'] as String?,
      localDate = json['local_date'] as String?,
      source = json['source']! as String,
      provenance = json['provenance']! as String,
      sourceSpan = json['source_span'] as String?;

  final String areaName;

  /// Null is unknown, never zero.
  final double? value;
  final String? unit;
  final String? localDate;

  /// `text`, `voice` or `manual`.
  final String source;

  /// `declared`, `inferred_confirmed` or `corrected`.
  final String provenance;
  final String? sourceSpan;
}

class UserSettings {
  UserSettings.fromJson(Json json)
    : theme = json['theme']! as String,
      language = json['language']! as String,
      textScale = (json['text_scale']! as num).toDouble(),
      defaultDepth = json['default_depth']! as String,
      coach = (json['coach']! as Json).cast<String, int>();

  final String theme;
  final String language;
  final double textScale;
  final String defaultDepth;
  final Map<String, int> coach;
}

class Notifications {
  Notifications.fromJson(Json json)
    : unread = json['unread']! as int,
      items = _items(json['notifications'], AppNotification.fromJson);

  final int unread;
  final List<AppNotification> items;
}

class AppNotification {
  AppNotification.fromJson(Json json)
    : id = json['id']! as String,
      kind = json['kind']! as String,
      text = json['text']! as String,
      refId = json['ref_id']! as String,
      read = json['read']! as bool;

  final String id;
  final String kind;
  final String text;

  /// The nudge or insight it is about.
  final String refId;
  final bool read;
}
