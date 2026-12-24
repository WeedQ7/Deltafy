import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:delta_sound/config/app_config.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/http_headers.dart';

/// Exception thrown when the YouTube search API cannot be reached.
class YouTubeException implements Exception {
  const YouTubeException(this.message);
  final String message;
  @override
  String toString() => 'YouTubeException: $message';
}

/// YouTube fallback search ("zero-failure search").
///
/// Uses the same best-effort pattern as [ClientIdResolver]: fetch the web
/// homepage, scrape the InnerTube API key/client config, POST to the search
/// endpoint. If anything is unavailable (offline, VPN-blocked, YouTube markup
/// changed) the result is `null`/throws — the caller falls back to the
/// friendly error message.
///
/// ⚠ Note: this talks to YouTube's private web API. If YouTube changes it the
/// fallback stops working exactly like the SoundCloud runtime resolver would.
/// It is best-effort, never allowed to hang a search forever.
class YouTubeService {
  YouTubeService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const Duration _budget = Duration(seconds: 12);
  static const Duration _requestTimeout = Duration(seconds: 10);

  String? _cachedKey;
  String? _cachedVersion;

  /// Searches for [query] and returns YouTube tracks (unfiltered by
  /// duration — YouTube does not reliably expose it in search results).
  Future<List<Track>> search(String query) {
    return _search(query).timeout(_budget, onTimeout: () => const []);
  }

  Future<List<Track>> _search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];

    final home = await _get('https://www.youtube.com');
    final key = _scrapeKey(home) ?? _cachedKey;
    if (key == null) throw const YouTubeException('No InnerTube key found');
    _cachedKey = key;
    _cachedVersion = _scrapeVersion(home) ?? _cachedVersion;

    final body = jsonEncode({
      'context': {
        'client': {
          'clientName': 'WEB',
          'clientVersion': _cachedVersion ?? '2.20250707.00.00',
          'hl': 'en',
          'gl': 'US',
        },
      },
      'query': q,
    });

    final res = await _client
        .post(
          Uri.parse('https://www.youtube.com/youtubei/v1/search?key=$key'),
          headers: {
            ...HttpHeaders.youtube,
            'Content-Type': 'application/json',
          },
          body: body,
        )
        .timeout(_requestTimeout);

    if (res.statusCode != 200) {
      throw YouTubeException('HTTP ${res.statusCode}');
    }

    final decoded = jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) {
      throw const YouTubeException('Unexpected response body.');
    }

    final tracks = <Track>[];
    _collectVideos(decoded, tracks);
    return tracks;
  }

  Future<String> _get(String url) async {
    final res = await _client
        .get(AppConfig.proxied(Uri.parse(url)),
            headers: HttpHeaders.youtube)
        .timeout(_requestTimeout);
    if (res.statusCode != 200) {
      throw YouTubeException('homepage status ${res.statusCode}');
    }
    return res.body;
  }

  /// Recursively walks the InnerTube response and picks up any video-like
  /// objects. Robust to markup changes (content shapes vary).
  void _collectVideos(dynamic node, List<Track> out, {int depth = 0}) {
    if (depth > 60) return;
    if (node is Map<String, dynamic>) {
      final id = node['videoId'];
      if (id is String && id.length >= 6 && id.length <= 20) {
        final track = _trackFromNode(id, node);
        if (track != null && !out.any((t) => t.id == track.id)) out.add(track);
      }
      for (final v in node.values) {
        _collectVideos(v, out, depth: depth + 1);
      }
    } else if (node is List) {
      for (final v in node) {
        _collectVideos(v, out, depth: depth + 1);
      }
    }
  }

  Track? _trackFromNode(String videoId, Map<String, dynamic> node) {
    // Title: nested runs / simpleText / string.
    String? title;
    for (final key in ['title', 'headline', 'simpleText', 'text']) {
      title = _deepText(node, key);
      if (title != null && title.isNotEmpty) break;
    }
    if (title == null || title.isEmpty) return null;

    // Channel/artist.
    String? artist;
    for (final key in ['channelText', 'longBylineText', 'shortBylineText', 'ownerText', 'ownerName']) {
      artist = _deepText(node, key);
      if (artist != null && artist.isNotEmpty) break;
    }
    if (artist == null || artist.isEmpty) artist = 'Unknown artist';

    // Artwork: any URL under i.ytimg.com.
    String? artwork;
    _findArtwork(node, (u) => artwork = u);

    // Duration (best effort).
    int durationMs = 0;
    for (final key in ['durationText', 'lengthText']) {
      final t = _deepText(node, key);
      if (t != null && t.contains(RegExp(r'^\d'))) {
        durationMs = _parseDuration(t);
        if (durationMs > 0) break;
      }
    }

    return Track.youtube(
      id: videoId,
      title: title,
      artist: artist,
      artworkUrl: artwork,
      durationMs: durationMs,
    );
  }

  /// Finds the text of the key's nested string anywhere inside [node].
  String? _deepText(Map<String, dynamic> node, String key, [int depth = 0]) {
    if (depth > 8) return null;
    for (final entry in node.entries) {
      if (entry.key == key) {
        final v = entry.value;
        if (v is String && v.isNotEmpty) return v;
        if (v is Map) {
          final runs = v['runs'];
          if (runs is List && runs.isNotEmpty) {
            final txt = runs
                .map((r) => (r is Map ? r['text'] as String? : null) ?? '')
                .join();
            if (txt.isNotEmpty) return txt;
          }
          final simple = v['simpleText'];
          if (simple is String && simple.isNotEmpty) return simple;
          final r = _deepText(v as Map<String, dynamic>, 'text', depth + 1);
          if (r != null && r.isNotEmpty) return r;
        }
      }
      final v = entry.value;
      if (v is Map<String, dynamic>) {
        final r = _deepText(v, key, depth + 1);
        if (r != null && r.isNotEmpty) return r;
      } else if (v is List) {
        for (final item in v) {
          if (item is Map<String, dynamic>) {
            final r = _deepText(item, key, depth + 1);
            if (r != null && r.isNotEmpty) return r;
          }
        }
      }
    }
    return null;
  }

  void _findArtwork(dynamic node, void Function(String url) onFound, {int depth = 0}) {
    if (depth > 60) return;
    if (node is Map<String, dynamic>) {
      for (final v in node.values) {
        if (v is String && v.contains('i.ytimg.com')) {
          onFound(v);
          return;
        }
        _findArtwork(v, onFound, depth: depth + 1);
      }
    } else if (node is List) {
      for (final v in node) {
        _findArtwork(v, onFound, depth: depth + 1);
      }
    }
  }

  int _parseDuration(String text) {
    // Handles "M:SS" and "H:MM:SS".
    final parts = text.split(RegExp(r'[^\d:]')).where((p) => p.isNotEmpty).toList();
    if (parts.length < 2) return 0;
    try {
      if (parts.length == 2) {
        final m = int.parse(parts[0]);
        final s = int.parse(parts[1]);
        return (m * 60 + s) * 1000;
      }
      final h = int.parse(parts[0]);
      final m = int.parse(parts[1]);
      final s = int.parse(parts[2]);
      return ((h * 60 + m) * 60 + s) * 1000;
    } catch (_) {
      return 0;
    }
  }

  String? _scrapeKey(String html) {
    for (final pattern in [
      RegExp('''"INNERTUBE_API_KEY"\s*:\s*"([^"]{20,})"'''),
      RegExp('''"API_KEY"\s*:\s*"([^"]{20,})"'''),
      RegExp(r'''INNERTUBE_API_KEY&quot;\s*:\s*&quot;([^&]{20,})'''),
    ]) {
      final m = pattern.firstMatch(html);
      if (m != null) return m.group(1);
    }
    return null;
  }

  String? _scrapeVersion(String html) {
    final m = RegExp('''"INNERTUBE_CLIENT_VERSION"\s*:\s*"([^"]+)"''')
        .firstMatch(html);
    return m?.group(1);
  }

  /// Returns a direct audio URL for a YouTube track, or `null` if unavailable.
  ///
  /// A direct stream URL requires an extraction backend: YouTube's API only
  /// serves video metadata. Set `YOUTUBE_EXTRACTOR_URL` at build/run time to
  /// a yt-dlp / Piped-style endpoint exposing:
  ///   POST {url}  →  JSON {"streamUrl": "…"}
  Future<String?> resolveStreamUrl(Track track) async {
    final endpoint = AppConfig.youtubeExtractorUrl;
    if (endpoint.isEmpty || !track.isYouTube) return null;
    try {
      final res = await _client
          .post(
            Uri.parse(endpoint),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'url': track.permalinkUrl ??
                'https://www.youtube.com/watch?v=${track.id}'}),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) {
        final url = decoded['streamUrl'];
        if (url is String && url.isNotEmpty) return url;
      }
      return res.body.trim().isEmpty ? null : res.body.trim();
    } on Exception catch (_) {
      return null;
    }
  }

  void dispose() => _client.close();
}
