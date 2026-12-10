Map<String, Object?> proposalBody({
  List<String> areas = const [],
  String status = 'pending',
}) => {
  'id': 'p1',
  'kind': 'activate_areas',
  'status': status,
  'areas': [
    for (final name in areas) {'id': name, 'name': name},
  ],
  'metrics': <Object?>[],
};

Map<String, Object?> message(
  String id,
  String text, {
  String role = 'coach',
  String? label,
  String? insightId,
  Map<String, Object?>? proposal,
}) => {
  'id': id,
  'role': role,
  'channel': 'text',
  'label': label,
  'text': text,
  'confidence': null,
  'insight_id': insightId,
  'created_at': '2026-12-10T12:00:00Z',
  'proposal': ?proposal,
};

/// The answer to sending a message.
(int, Object?) exchange(
  String reply, {
  String asked = 'asked',
  String label = 'observation',
  String? insightId,
  Map<String, Object?>? proposal,
}) => (
  201,
  {
    'message': message('m1', asked, role: 'user'),
    'reply': message(
      'm2',
      reply,
      label: label,
      insightId: insightId,
      proposal: proposal,
    ),
  },
);
