/// Stub for platforms without local TLS control (web, mobile).
///
/// The real implementation lives in `safe_http_overrides_io.dart`
/// (dart:io) and is picked via conditional import in `main.dart`.
class SafeHttpOverrides {
  static void install() {
    // No local TLS control available on this platform. Default validation applies.
  }

  static void setProxy(String? host, String? port) {
    // Proxying is not available on this platform.
  }
}
