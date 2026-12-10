(int, Object?) settingsReply({
  String theme = 'system',
  String language = 'en',
  double textScale = 1,
  String depth = 'essential',
}) => (
  200,
  {
    'theme': theme,
    'language': language,
    'text_scale': textScale,
    'default_depth': depth,
    'coach': {'inference': 2, 'intervention': 2, 'autonomy': 1, 'tolerance': 2},
  },
);
