import 'dart:ui';

/// Dotify / Spotify inspired matte-black palette.
///
/// Background `#0E0E10`, cards `#18181C`, semi-transparent tiles
/// `rgba(255,255,255,0.05)` — exactly the dark/glass aesthetic from the
/// Dotify reference.
class AppColors {
  const AppColors._();

  /// Primary matte-black background (#0E0E10).
  static const background = Color(0xFF0E0E10);
  static const backgroundGradientEnd = Color(0xFF14141A);

  /// Card / tile surfaces.
  static const surface = Color(0xFF18181C);
  static const surfaceHighlight = Color(0xFF222228);

  /// Semi-transparent plank (rgba 255,255,255,0.05).
  static const tile = Color.fromRGBO(255, 255, 255, 0.05);
  static const tileBorder = Color.fromRGBO(255, 255, 255, 0.08);

  /// Accent (Spotify green).
  static const primary = Color(0xFF1DB954);
  static const primaryDark = Color(0xFF0E3D1D);

  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color.fromRGBO(255, 255, 255, 0.6);
  static const textMuted = Color.fromRGBO(255, 255, 255, 0.38);
}
