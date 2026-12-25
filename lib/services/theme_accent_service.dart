import 'package:flutter/foundation.dart';
import 'package:delta_sound/services/app_settings_service.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// Wires the accent picker to the mutable [AppColors] palette and the
/// app theme, so changing the accent re-themes the whole UI instantly.
class ThemeAccentService extends ChangeNotifier {
  ThemeAccentService(this._settings);

  final AppSettingsService _settings;

  AccentAccent get accent => _settings.accent;

  void select(AccentAccent accent) {
    AppColors.setPrimary(accent.themeColor);
    _settings.setAccent(accent);
    notifyListeners();
  }

  /// Called once after the settings are loaded — re-applies the saved accent.
  void applyLoaded() {
    AppColors.setPrimary(_settings.accent.themeColor);
    notifyListeners();
  }
}
