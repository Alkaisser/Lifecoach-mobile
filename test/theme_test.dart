import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifecoach/app/theme.dart';
import 'package:material_ui/material_ui.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  for (final (name, t) in [
    ('light', AppTokens.light),
    ('dark', AppTokens.dark),
  ]) {
    test('$name text colour pairs meet AA contrast (NFR-10)', () {
      for (final (foreground, background) in [
        (t.ink, t.background),
        (t.ink, t.surface),
        (t.mute, t.background),
        (t.mute, t.surface),
        (t.accent, t.background),
        (t.accent, t.surface),
        (t.onAccent, t.accent),
        (t.onBubble, t.bubble),
      ]) {
        expect(
          contrast(foreground, background),
          greaterThanOrEqualTo(4.5),
          reason: '$foreground on $background',
        );
      }
    });
  }

  test('UI uses Instrument Sans and the Kairos voice uses Newsreader', () {
    final theme = buildTheme(Brightness.light);
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Instrument Sans');
    expect(theme.extension<AppTokens>()?.kairosVoice.fontFamily, 'Newsreader');
  });
}
