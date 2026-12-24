import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:delta_sound/config/app_config.dart';
import 'package:delta_sound/services/http_headers.dart';

/// Resolves a fresh SoundCloud `client_id` straight from the public web player.
///
/// SoundCloud embeds its client_id inside the bundled app JS. We fetch the
/// homepage, then the referenced JS asset(s), and extract the id with a regex.
///
/// This keeps the app working even when the static IDs in
/// `kSoundCloudClientIds` get rotated. If anything fails (offline, CORS on
/// web without a proxy, SoundCloud markup changes) [resolve] returns `null`
/// quickly and callers fall back to the static list — search is never blocked
/// for long waiting on this best-effort probe.
class ClientIdResolver {
  ClientIdResolver({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Hard budget for the whole probe: homepage + a few JS bundles.
  static const Duration _budget = Duration(seconds: 10);

  Future<String?> resolve() {
    return _resolve().timeout(_budget, onTimeout: () => null);
  }

  Future<String?> _resolve() async {
    try {
      final home = await _get('https://soundcloud.com');

      // Some pages embed the id directly in the bootstrap JSON.
      final direct = _findClientId(home);
      if (direct != null) return direct;

      // Otherwise scan the app JS assets (deduped, capped to stay fast).
      final jsUrls = _findJsUrls(home).toSet().toList();
      for (final url in jsUrls.take(5)) {
        final js = await _get(url);
        final id = _findClientId(js);
        if (id != null) return id;
      }
    } on Exception catch (_) {
      return null;
    }
    return null;
  }

  Future<String> _get(String url) async {
    final res = await _client
        .get(AppConfig.proxied(Uri.parse(url)),
            headers: HttpHeaders.soundCloud)
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) throw Exception('status ${res.statusCode}');
    return res.body;
  }

  List<String> _findJsUrls(String html) {
    return RegExp(
      r'https://[a-z0-9-]+\.sndcdn\.com/assets/[a-zA-Z0-9_./-]+\.js',
    ).allMatches(html).map((m) => m.group(0)!).toList();
  }

  String? _findClientId(String source) {
    // Covers:  client_id:"…"  ·  "client_id":"…"  ·  client_id=…&  ·  client_id%3D…
    final patterns = <RegExp>[
      RegExp(r"""client_id["']?\s*[:=]\s*["']([A-Za-z0-9]{20,64})["']"""),
      RegExp(r'client_id=([A-Za-z0-9]{20,64})'),
      RegExp(r'client_id%3D([A-Za-z0-9]{20,64})'),
    ];
    for (final pattern in patterns) {
      final id = pattern.firstMatch(source)?.group(1);
      if (id != null && id.length >= 20 && id.length <= 64) return id;
    }
    return null;
  }

  void dispose() => _client.close();
}
