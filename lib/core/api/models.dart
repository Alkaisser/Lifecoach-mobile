typedef Json = Map<String, Object?>;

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
      aspiration = json['aspiration'] as String?,
      active = json['active']! as bool,
      priorityRank = json['priority_rank'] as int?;

  final String id;
  final String name;
  final String icon;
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
      value = (json['value'] as num?)?.toDouble(),
      unit = json['unit'] as String?,
      knowledgeState = json['knowledge_state']! as String;

  final String id;
  final int version;
  final String areaId;

  /// `yyyy-mm-dd`, null when the moment is unknown.
  final String? localDate;

  /// Null is unknown, never zero.
  final double? value;
  final String? unit;
  final String knowledgeState;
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
    this.clientRecordId,
  });

  final String areaId;

  /// `text`, `voice` or `manual`.
  final String source;
  final double? value;
  final String? unit;
  final String? knowledgeState;
  final DateTime? occurredStart;

  /// The same one when retrying a creation; corrections do not take it.
  final String? clientRecordId;

  Json toJson() => {
    'area_id': areaId,
    'source': source,
    'value': ?value,
    'unit': ?unit,
    'knowledge_state': ?knowledgeState,
    'occurred_start': ?occurredStart?.toUtc().toIso8601String(),
    'client_record_id': ?clientRecordId,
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
