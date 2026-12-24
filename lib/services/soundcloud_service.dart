import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:delta_sound/config/app_config.dart';
import 'package:delta_sound/config/client_ids.dart';
import 'package:delta_sound/models/track.dart';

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
/// Uses the same `client_id` query parameter the official web player uses
/// to stream MP3s. It tries each ID in [kSoundCloudClientIds] and caches
/// the first one that returns results, so a single working ID is enough.
class SoundCloudService {
  SoundCloudService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  String? _activeClientId;

  /// Searches for [query] and returns only music tracks that are
  /// streamable and 1–10 minutes long (filters out podcasts / "blog" audio).
  Future<List<Track>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];

    // Try the previously-working client ID first, then the rest.
    final ids = _activeClientId != null
        ? <String>[_activeClientId!, ...kSoundCloudClientIds.where((e) => e != _activeClientId)]
        : kSoundCloudClientIds;

    Exception? lastError;
    var gotResponse = false;
    for (final clientId in ids) {
      try {
        final tracks = await _searchWith(q, clientId);
        gotResponse = true;
        if (tracks.isNotEmpty) {
          _activeClientId = clientId;
          return tracks;
        }
        // Valid (200) but filtered down to nothing — try the next ID too.
      } on SoundCloudException catch (e) {
        lastError = e;
      }
    }
    // A real response came back but no music matched the filter.
    if (gotResponse) return const [];
    throw lastError ?? const SoundCloudException('All client IDs failed.');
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
        .get(_applyProxy(uri), headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 15));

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
      final t = Track.fromJson(item);

      final isStreamable =
          item['streamable'] == true || item['stream_url'] != null;
      final inRange = t.durationMs >= AppConfig.minDurationMs &&
          t.durationMs <= AppConfig.maxDurationMs;

      if (isStreamable && inRange) tracks.add(t);
    }
    return tracks;
  }

  /// Resolves a playable MP3 stream URL for [track].
  ///
  /// Returns the `…/tracks/{id}/stream?client_id=…` URL. `just_audio`
  /// follows the 302 redirect to the SoundCloud CDN automatically, so
  /// callers never have to deal with a null/empty URI.
  Future<String> resolveStreamUrl(Track track) async {
    final clientId = _activeClientId ?? kSoundCloudClientIds.first;
    final uri = Uri.https('api.soundcloud.com', 'tracks/${track.id}/stream', {
      'client_id': clientId,
    });
    return _applyProxy(uri).toString();
  }

  /// Routes the request through [AppConfig.webProxyUrl] when set (web CORS).
  Uri _applyProxy(Uri uri) {
    if (AppConfig.webProxyUrl.isEmpty) return uri;
    return Uri.parse('${AppConfig.webProxyUrl}/')
        .replace(queryParameters: {'url': uri.toString()});
  }

  void dispose() => _client.close();
}
