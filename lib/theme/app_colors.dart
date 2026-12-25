import 'package:flutter/material.dart';

/// Centralized palette — strict Dotify matte-black look:
/// background `#0C0C0E`, cards `#141418`, blur tiles `#1E1E24`,
/// white text on grey `#8A8A93`.
///
/// [primary] and [primaryDark] are mutable so the accent theme picker
/// (Настройки → Тема акцента) can switch them at runtime. Everything is
/// read at build time, so updating them via [setPrimary] is enough to
/// re-theme the whole UI.
class AppColors {
  AppColors._();

  /// Primary matte-black background.
  static const background = Color(0xFF0C0C0E);
  static const backgroundGradientEnd = Color(0xFF121217);

  /// Card / tile surfaces.
  static const surface = Color(0xFF141418);
  static const surfaceHighlight = Color(0xFF1E1E24);

  /// Transparent tile backgrounds.
  static const tile = Color.fromRGBO(255, 255, 255, 0.05);
  static const tileBorder = Color.fromRGBO(255, 255, 255, 0.08);
  static const tileStrong = Color.fromRGBO(255, 255, 255, 0.09);

  /// Dynamic accent color — updated by the accent picker.
  static Color _primary = const Color(0xFFFFFFFF);
  static Color _primaryDark = const Color(0xFF3A3A3F);
  static Color get primary => _primary;
  static Color get primaryDark => _primaryDark;

  /// Recolors the whole app (logo, icons, sliders, equalizer) at runtime.
  static void setPrimary(Color color) {
    _primary = color;
    _primaryDark = Color.lerp(color, const Color(0xFF000000), 0.5) ?? color;
  }

  /// White text, grey secondary text — never tied to the accent.
  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF8A8A93);
  static const textMuted = Color(0xFF6E6E77);
}
