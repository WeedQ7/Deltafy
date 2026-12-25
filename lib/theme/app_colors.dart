import 'dart:ui';

/// Deep Dotify / Spotify matte-black palette.
///
/// Background `#0C0C0E`, cards `#141418`, blur tiles `#1E1E24`,
/// white text, muted gray `#8A8A93`.
class AppColors {
  const AppColors._();

  /// Primary matte-black background.
  static const background = Color(0xFF0C0C0E);
  static const backgroundGradientEnd = Color(0xFF121217);

  /// Card / tile surfaces.
  static const surface = Color(0xFF141418);
  static const surfaceHighlight = Color(0xFF1E1E24);

  /// Semi-transparent plank (rgba 255,255,255,0.05).
  static const tile = Color.fromRGBO(255, 255, 255, 0.05);
  static const tileBorder = Color.fromRGBO(255, 255, 255, 0.08);
  static const tileStrong = Color.fromRGBO(255, 255, 255, 0.09);

  /// Accent — Spotify-ish green.
  static const primary = Color(0xFF1DB954);
  static const primaryDark = Color(0xFF0E3D1D);

  /// Text — pure white + muted gray.
  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF8A8A93);
  static const textMuted = Color(0xFF5C5C66);
}
