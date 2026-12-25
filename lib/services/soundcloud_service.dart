import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:delta_sound/config/app_config.dart';
import 'package:delta_sound/config/client_ids.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/client_id_resolver.dart';
import 'package:delta_sound/services/http_headers.dart';

/// Exception thrown when the SoundCloud API cannot be reached or returns
/// unusable data for every available client ID.
class SoundCloudException implements Exception {
  const SoundCloudException(this.message);
  final String message;
  @override
  String toString() => 'SoundCloudException: $message';
}

/// Thin, dependency-light wrapper around the public SoundCloud API.
///
/// Uses the same `client_id` query parameter the official web player uses.
/// Candidate order per request: a freshly-resolved live id (from the web
/// player, once), a previously-working id, then the static fallback list.
/// The first working id is cached for reuse. A failed id is removed (for
/// the session) so playback can retry with the next candidate instead of
/// dropping into a UI dead-end.
class SoundCloudService {
  SoundCloudService({http.Client? client}) : _client = client ?? http.Client();

  http.Client _client;
  ClientIdResolver? _resolver;
  String? _activeClientId;
  String? _resolvedDynamicId;
  DateTime? _lastDynamicAttempt;
  final List<String> _failedClientIds = [];

  /// Hard 5-second budget on any single network call, per spec.
  static const Duration _requestTimeout = Duration(seconds: 5);

  /// How long to wait before re-probing for a dynamic client_id after a
  /// failed attempt (avoids delaying every search when offline / proxyless).
  static const Duration _dynamicRetryAfter = Duration(minutes: 15);

  /// Public static fallback list (read-only view for callers).
  List<String> get fallbackClientIds => List.unmodifiable(kSoundCloudClientIds);

  String? get activeClientId => _activeClientId;

  /// Searches for [query] and returns only music tracks that are
  /// streamable and 1–10 minutes long (filters out podcasts / "blog" audio).
  ///
  /// Returns an empty list when SoundCloud answers but nothing matches the
  /// filter. Throws [SoundCloudException] only when every candidate id fails.
  Future<List<Track>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];

    final candidates = await orderedCandidates();

    Exception? lastError;
    var gotResponse = false;
    for (final clientId in candidates) {
      try {
        final tracks = await _searchWith(q, clientId);
        gotResponse = true;
        if (tracks.isNotEmpty) {
          _activeClientId = clientId;
          return tracks;
        }
        // Valid (200) but filtered down to nothing — try the next ID too.
      } on Exception catch (e) {
        // Socket errors, timeouts, CORS-blocked web calls, proxy failures:
        // remember and try the next ID instead of aborting the search.
        _failedClientIds.add(clientId);
        lastError = e;
      }
    }
    // A real response came back but no music matched the filter.
    if (gotResponse) return const [];
    throw lastError ?? const SoundCloudException('All client IDs failed.');
  }

  /// All candidate client ids in preference order (live first, static
  /// fallbacks last), excluding ids already marked unusable.
  Future<List<String>> orderedCandidates() async {
    final result = <String>[];
    final dynamicId = await _resolveDynamicId();
    if (dynamicId != null && !_failedClientIds.contains(dynamicId)) {
      result.add(dynamicId);
    }
    final active = _activeClientId;
    if (active != null && !result.contains(active) && !_failedClientIds.contains(active)) {
      result.add(active);
    }
    for (final id in kSoundCloudClientIds) {
      if (result.contains(id) || _failedClientIds.contains(id)) continue;
      result.add(id);
    }
    return result;
  }

  /// Remembers a client id that produced an error — it will not be used
  /// again in this session (so the fallback path takes over).
  void markClientIdUnusable(String clientId) {
    if (!_failedClientIds.contains(clientId)) _failedClientIds.add(clientId);
    if (_activeClientId == clientId) _activeClientId = null;
  }

  /// Builds the direct progressive-MP3 stream URL for [track].
  ///
  /// Returns the raw `api.soundcloud.com/tracks/{id}/stream?client_id=…`
  /// URL — NOT proxy-wrapped. `just_audio` follows the 302 redirect to the
  /// CDN automatically.
  String buildStreamUrl(Track track, String clientId) {
    final uri = Uri.https('api.soundcloud.com', 'tracks/${track.id}/stream', {
      'client_id': clientId,
    });
    return uri.toString();
  }

  /// Resolves a live client_id from SoundCloud's web player.
  ///
  /// The successful result is cached for the session. A failed attempt is
  /// cached too (with a cooldown) so an offline / unreachable web (or a
  /// proxyless browser) does not stall every search for seconds.
  Future<String?> _resolveDynamicId() async {
    if (_resolvedDynamicId != null) return _resolvedDynamicId;
    final now = DateTime.now();
    if (_lastDynamicAttempt != null &&
        now.difference(_lastDynamicAttempt!) < _dynamicRetryAfter) {
      return null; // recently failed — use static list immediately
    }
    _lastDynamicAttempt = now;
    try {
      final resolver = _resolver ??= ClientIdResolver();
      _resolvedDynamicId = await resolver.resolve();
    } on Exception catch (_) {
      _resolvedDynamicId = null;
    }
    return _resolvedDynamicId;
  }

  Future<List<Track>> _searchWith(String query, String clientId) async {
    final uri = Uri.https('api.soundcloud.com', 'tracks', {
      'client_id': clientId,
      'q': query,
      'limit': '${AppConfig.searchLimit}',
      'filter': 'public',
      'linked_partitioning': '1',
    });

    final response = await _client
        .get(AppConfig.proxied(uri), headers: HttpHeaders.soundCloud)
        .timeout(_requestTimeout);

    if (response.statusCode != 200) {
      throw SoundCloudException('HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const SoundCloudException('Unexpected response body.');
    }

    final tracks = <Track>[];
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) continue;
      final isStreamable =
          item['streamable'] == true || item['stream_url'] != null;
      if (!isStreamable) continue;

      // One malformed entry must not sink the whole page of results.
      final Track? t;
      try {
        t = Track.fromJson(item);
      } on Object catch (_) {
        continue;
      }

      final inRange = t.durationMs >= AppConfig.minDurationMs &&
          t.durationMs <= AppConfig.maxDurationMs;
      if (inRange) tracks.add(t);
    }
    return tracks;
  }

  /// Recreates the underlying HTTP client so a runtime proxy change
  /// (Settings → Прокси) takes effect on the next request.
  void recreateClient() {
    try {
      _client.close();
    } catch (_) {}
    _client = http.Client();
    _resolver?.dispose();
    _resolver = null;
  }

  void dispose() {
    _client.close();
    _resolver?.dispose();
  }
}
