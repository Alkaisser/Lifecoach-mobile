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
