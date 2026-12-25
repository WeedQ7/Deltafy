import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted app settings: accent theme + proxy mode.
///
/// Loaded once at startup (never blocks the UI — the defaults are used
/// until [load] finishes). Every mutation is kept in memory and saved to
/// shared_preferences.
class AppSettingsService extends ChangeNotifier {
  AppSettingsService();

  // ── Accent ──────────────────────────────────────────────────────────────

  AccentAccent _accent = AccentAccent.dotifyWhite;
  AccentAccent get accent => _accent;

  // ── Proxy ────────────────────────────────────────────────────────────────

  ProxyMode _proxyMode = ProxyMode.builtin;
  ProxyMode get proxyMode => _proxyMode;

  String _proxyHost = '';
  String _proxyPort = '';
  String get proxyHost => _proxyHost;
  String get proxyPort => _proxyPort;

  // ── Load/save ────────────────────────────────────────────────────────────

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final accentName = prefs.getString('accent');
      if (accentName != null) {
        _accent = AccentAccent.values.firstWhere(
          (a) => a.name == accentName,
          orElse: () => AccentAccent.dotifyWhite,
        );
      }
      final modeName = prefs.getString('proxy_mode');
      if (modeName != null) {
        _proxyMode = ProxyMode.values.firstWhere(
          (m) => m.name == modeName,
          orElse: () => ProxyMode.builtin,
        );
      }
      _proxyHost = prefs.getString('proxy_host') ?? '';
      _proxyPort = prefs.getString('proxy_port') ?? '';
      notifyListeners();
    } catch (_) {
      // Persistence is best-effort — defaults apply.
    }
  }

  Future<void> setAccent(AccentAccent accent) async {
    if (_accent == accent) return;
    _accent = accent;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('accent', accent.name);
    } catch (_) {}
  }

  Future<void> setProxyMode(ProxyMode mode) async {
    if (_proxyMode == mode) return;
    _proxyMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('proxy_mode', mode.name);
    } catch (_) {}
  }

  Future<void> setProxy(String host, String port) async {
    _proxyHost = host.trim();
    _proxyPort = port.trim();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('proxy_host', _proxyHost);
      await prefs.setString('proxy_port', _proxyPort);
    } catch (_) {}
  }

  /// True when the "Свой прокси" mode has a plausible host:port pair.
  bool get hasCustomProxy {
    if (_proxyMode != ProxyMode.custom) return false;
    if (_proxyHost.isEmpty || _proxyPort.isEmpty) return false;
    final port = int.tryParse(_proxyPort);
    return port != null && port > 0 && port <= 65535;
  }
}

/// Accent theme presets (theme/Colors of the whole app).
enum AccentAccent {
  dotifyWhite('Dotify White', 0xFFFFFFFF, 0xFF404047),
  neonViolet('Neon Violet', 0xFFA855F7, 0xFF6B21A8),
  cyberpunkGreen('Cyberpunk Green', 0xFF10B981, 0xFF065F46),
  bloodRed('Blood Red', 0xFFEF4444, 0xFF7F1D1D),
  iceBlue('Ice Blue', 0xFF38BDF8, 0xFF0369A1);

  const AccentAccent(this.label, this.color, this.darkColor);

  final String label;
  final int color;
  final int darkColor;

  Color get themeColor => Color(color);
  Color get darkThemeColor => Color(darkColor);
}

enum ProxyMode {
  /// Built-in (not deployed — honest label).
  builtin,

  /// No proxy — connections go straight (subject to network rules).
  off,

  /// User-provided HTTP proxy host:port.
  custom;
}
