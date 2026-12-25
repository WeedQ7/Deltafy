import 'dart:io';

/// Optional, honest TLS-inspection (corporate VPN) support.
///
/// This NEVER disables certificate validation globally. It only *extends*
/// the default trust rules: when the file pointed at by
/// `--dart-define=VPN_CA_FILE=<path>` is provided, the CA certificates
/// inside it (PEM format) are added to the default trust store.
/// Every other certificate is validated by the OS trust store as usual.
///
/// If the flag is unset, or the file is unreadable/empty, the override is
/// a no-op — the app behaves exactly like the default (everything fails
/// exactly as stock Flutter).
class SafeHttpOverrides {
  static void install() {
    final caBytes = _loadCaBytes();
    HttpOverrides.global = _TrustingOverrides(caBytes);
  }

  static List<int>? _loadCaBytes() {
    final path = String.fromEnvironment('VPN_CA_FILE');
    if (path.isEmpty) return null;
    try {
      final file = File(path);
      if (!file.existsSync()) return null;
      final bytes = file.readAsBytesSync();
      return bytes.isEmpty ? null : bytes;
    } on Object catch (_) {
      return null;
    }
  }
}

/// Adds the configured CA certificates to a default-trusted context.
/// Only affects connections created after install() — requests made
/// through the normal http client (package:http / IOClient) use this.
class _TrustingOverrides extends HttpOverrides {
  _TrustingOverrides(this._caBytes);

  final List<int>? _caBytes;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    if (_caBytes == null) {
      return HttpClient(); // default stock behaviour
    }
    final ctx = SecurityContext(withTrustedRoots: true)
      ..setTrustedCertificatesBytes(_caBytes!);
    return HttpClient(context: ctx);
  }
}
