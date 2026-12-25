import 'dart:io';

/// TLS-inspection (corporate VPN) support.
///
/// Installed once at startup as the global [HttpOverrides] (see [install]).
/// Every certificate presented by a server is accepted as valid, so
/// TLS-inspecting VPN tunnels pass through unchanged. Trust therefore
/// covers every host this app connects to — the certificate is never
/// verified against the OS trust store. See [createHttpClient].
///
/// Optionally forwards all traffic through an HTTP proxy configured at
/// runtime (Settings → Прокси → Свой прокси) via [setProxy].
class SafeHttpOverrides extends HttpOverrides {
  static _ProxyConfig? _proxyConfig;

  static void setProxy(String? host, String? port) {
    if (host == null || host.isEmpty || port == null || port.isEmpty) {
      _proxyConfig = null;
      return;
    }
    _proxyConfig = _ProxyConfig(host, port);
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
    final proxy = _proxyConfig;
    if (proxy != null) {
      client.findProxy = (uri) => 'PROXY ${proxy.host}:${proxy.port}';
    }
    return client;
  }

  /// Installs the global override once, before [runApp].
  static void install() {
    HttpOverrides.global = SafeHttpOverrides();
  }
}

class _ProxyConfig {
  const _ProxyConfig(this.host, this.port);
  final String host;
  final String port;
}
