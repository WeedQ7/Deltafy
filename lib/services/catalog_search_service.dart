import 'package:delta_sound/services/soundcloud_service.dart';
import 'package:delta_sound/services/youtube_service.dart';
import 'package:delta_sound/models/track.dart';

/// Exception thrown when every music source failed. Carries a friendly
/// message intended for the UI.
class CatalogSearchException implements Exception {
  const CatalogSearchException(this.message);
  final String message;
  @override
  String toString() => 'CatalogSearchException: $message';
}

/// The single friendly line shown when nothing could be loaded — never raw
/// socket/TLS/API errors to the user.
const String friendlyErrorMessage =
    'Не удалось подключиться к источнику. Попробуйте другой запрос или проверьте сеть';

/// Searches the music catalogue: SoundCloud first, YouTube as the
/// zero-failure fallback.
///
/// Rules (per spec):
///  • SoundCloud exception (403/socket/handshake/timeout) → YouTube
///  • SoundCloud returns empty → YouTube
///  • YouTube returns nothing / throws → [CatalogSearchException]
class CatalogSearchService {
  CatalogSearchService({SoundCloudService? soundCloud, YouTubeService? youtube})
      : _soundCloud = soundCloud ?? SoundCloudService(),
        _youtube = youtube ?? YouTubeService();

  final SoundCloudService _soundCloud;
  final YouTubeService _youtube;

  Future<List<Track>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];

    // 1. SoundCloud (preferred — has stable direct-MP3 playback).
    try {
      final tracks = await _soundCloud.search(q);
      if (tracks.isNotEmpty) return tracks;
    } catch (_) {
      // 2. Fall through to YouTube.
    }

    // 2. YouTube fallback — re-try once to absorb transient failures.
    try {
      final fallback = await _youtube.search(q);
      if (fallback.isNotEmpty) return fallback;
    } catch (_) {
      // 3. Both sources failed or returned nothing.
    }

    try {
      final retry = await _youtube.search(q);
      if (retry.isNotEmpty) return retry;
    } catch (_) {}

    throw const CatalogSearchException(friendlyErrorMessage);
  }

  void dispose() {
    _soundCloud.dispose();
    _youtube.dispose();
  }
}
