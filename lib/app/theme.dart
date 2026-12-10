import 'package:material_ui/material_ui.dart';

// Families are registered in pubspec.yaml once the files exist
// (see assets/fonts/README.md). Until then the fallbacks apply.
const _uiFont = 'Instrument Sans';
const _uiFallback = ['Roboto', 'sans-serif'];
const _voiceFont = 'Newsreader';
const _voiceFallback = ['Georgia', 'serif'];

/// Colour and type tokens of the v0.2 design.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.ink,
    required this.mute,
    required this.line,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.bubble,
    required this.onBubble,
    this.kairosVoice = const TextStyle(
      fontFamily: _voiceFont,
      fontFamilyFallback: _voiceFallback,
      fontSize: 16,
      height: 1.4,
    ),
  });

  static const light = AppTokens(
    background: Color(0xFFF7F5F0),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEEF1FA),
    ink: Color(0xFF202B3D),
    mute: Color(0xFF5F687A),
    line: Color(0xFFE6E2D8),
    accent: Color(0xFF4268C7),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFA9BCEB),
    bubble: Color(0xFF202B3D),
    onBubble: Color(0xFFF7F5F0),
  );

  static const dark = AppTokens(
    background: Color(0xFF191A1D),
    surface: Color(0xFF232428),
    surfaceAlt: Color(0xFF2C2D31),
    ink: Color(0xFFEDE7E0),
    mute: Color(0xFFA99F96),
    line: Color(0xFF393B40),
    accent: Color(0xFFB4A6F2),
    onAccent: Color(0xFF191A1D),
    accentSoft: Color(0xFFDAD3F8),
    bubble: Color(0xFF393B40),
    onBubble: Color(0xFFEDE7E0),
  );

  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color ink;
  final Color mute;
  final Color line;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color bubble;
  final Color onBubble;
  final TextStyle kairosVoice;

  @override
  AppTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? ink,
    Color? mute,
    Color? line,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? bubble,
    Color? onBubble,
    TextStyle? kairosVoice,
  }) {
    return AppTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      ink: ink ?? this.ink,
      mute: mute ?? this.mute,
      line: line ?? this.line,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      bubble: bubble ?? this.bubble,
      onBubble: onBubble ?? this.onBubble,
      kairosVoice: kairosVoice ?? this.kairosVoice,
    );
  }

  @override
  AppTokens lerp(AppTokens? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTokens(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceAlt: mix(surfaceAlt, other.surfaceAlt),
      ink: mix(ink, other.ink),
      mute: mix(mute, other.mute),
      line: mix(line, other.line),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      accentSoft: mix(accentSoft, other.accentSoft),
      bubble: mix(bubble, other.bubble),
      onBubble: mix(onBubble, other.onBubble),
      kairosVoice: TextStyle.lerp(kairosVoice, other.kairosVoice, t)!,
    );
  }
}

ThemeData buildTheme(Brightness brightness) {
  final tokens = brightness == Brightness.light
      ? AppTokens.light
      : AppTokens.dark;
  return ThemeData(
    brightness: brightness,
    fontFamily: _uiFont,
    fontFamilyFallback: _uiFallback,
    scaffoldBackgroundColor: tokens.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: tokens.accent,
      brightness: brightness,
      primary: tokens.accent,
      onPrimary: tokens.onAccent,
      secondaryContainer: tokens.surfaceAlt,
      onSecondaryContainer: tokens.accent,
      surface: tokens.background,
      surfaceContainer: tokens.surface,
      onSurface: tokens.ink,
      onSurfaceVariant: tokens.mute,
      outlineVariant: tokens.line,
    ),
    extensions: [tokens],
  );
}
