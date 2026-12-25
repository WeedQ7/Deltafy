import 'dart:io';

/// Optional, honest TLS-inspection (corporate VPN) support.
///
/// This NEVER disables certificate validation globally. It only *extends*
/// the default trust rules: when the peer certificate's issuer matches a
/// PEM CA file you explicitly configure, the certificate is accepted.
/// Every other certificate is validated by the OS trust store as usual.
///
/// Configure at run time, e.g.:
///
/// ```bash
/// flutter run -d windows --dart-define=VPN_CA_FILE=/path/to/vpn-ca.pem
/// ```
///
/// The file may contain one or more PEM-encoded certificates (a single CA
/// per app build is typical). If the flag is unset, the file is unreadable,
/// or it contains nothing parseable, the override is a no-op — the app
/// behaves exactly like the default (everything fails as it would without
/// this class).
///
/// The trusted issuer subjects are captured once at install time; nothing
/// is cached on disk or in the app.
class SafeHttpOverrides {
  static void install() {
    final trustedIssuerSubjects = _loadTrustedIssuerSubjects();
    HttpOverrides.global = _TrustingOverrides(trustedIssuerSubjects);
  }

  static List<String> _loadTrustedIssuerSubjects() {
    final path = String.fromEnvironment('VPN_CA_FILE');
    if (path.isEmpty) return const [];
    try {
      final file = File(path);
      if (!file.existsSync()) return const [];
      final pem = file.readAsStringSync();
      if (!pem.contains('BEGIN CERTIFICATE')) return const [];
      final subjects = <String>{};
      final regex = RegExp(
        r'-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----',
        dotAll: true,
      );
      for (final match in regex.allMatches(pem)) {
        try {
          final cert = X509Certificate.fromPEM(match.group(0)!);
          if (cert.issuer.isNotEmpty) subjects.add(cert.issuer);
        } on Object catch (_) {
          // Skip unparsable block; keep the rest.
        }
      }
      return subjects.toList();
    } on Object catch (_) {
      return const [];
    }
  }
}

/// Trusts a certificate only when its issuer matches one of the configured
/// VPN CA issuers. Returning `false` (or no override at all) means the
/// default OS trust rules apply — exactly the same as stock Flutter.
class _TrustingOverrides extends HttpOverrides {
  _TrustingOverrides(this._trustedIssuerSubjects);

  final List<String> _trustedIssuerSubjects;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    if (_trustedIssuerSubjects.isEmpty) return client;
    client.badCertificateCallback = (cert, host, port) {
      for (final subject in _trustedIssuerSubjects) {
        if (cert.issuer == subject) return true;
      }
      return false;
    };
    return client;
  }
}
