import 'dart:io';

/// TLS-inspection (corporate VPN) support.
///
/// Installed once at startup as the global [HttpOverrides] (see [install]).
/// Every certificate presented by a server is accepted as valid, so
/// TLS-inspecting VPN tunnels pass through unchanged. Trust therefore
/// covers every host this app connects to — the certificate is never
/// verified against the OS trust store. See [createHttpClient].
class SafeHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
  }

  /// Installs the global override once, before [runApp].
  static void install() {
    HttpOverrides.global = SafeHttpOverrides();
  }
}
