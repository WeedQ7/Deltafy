import 'package:flutter/foundation.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/soundcloud_service.dart';

/// The source selector shown in the Search tab.
enum SourceFilter {
  all,
  soundCloud,
  youtube,
  vk;
}

/// Error thrown when the selected source is not available in this build.
class SourceAvailabilityException implements Exception {
  const SourceAvailabilityException(this.source);
  final String source;

  @override
  String toString() => 'SourceAvailabilityException: $source';
}

/// Multi-source routing layer.
///
/// Currently only SoundCloud is live. YouTube Music and VK Music are
/// listed (and selectable) so the UI can be wired up, but they are honestly
/// reported as UNAVAILABLE — no public, unauthenticated, redistributable
/// API exists for either, so they must never be presented as working.
class MultiSourceService extends ChangeNotifier {
  MultiSourceService({required SoundCloudService soundCloud})
      : _soundCloud = soundCloud;

  final SoundCloudService _soundCloud;
  SourceFilter _filter = SourceFilter.all;

  SourceFilter get filter => _filter;

  bool isAvailable(SourceFilter filter) =>
      filter == SourceFilter.all || filter == SourceFilter.soundCloud;

  void setFilter(SourceFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  /// Searches through the selected source (or SoundCloud for [all]).
  ///
  /// Throws [SourceAvailabilityException] for sources that are not
  /// available in this build so the UI can show a friendly status.
  Future<List<Track>> search(String query) async {
    switch (_filter) {
      case SourceFilter.all:
      case SourceFilter.soundCloud:
        return _soundCloud.search(query);
      case SourceFilter.youtube:
        throw const SourceAvailabilityException('YouTube Music');
      case SourceFilter.vk:
        throw const SourceAvailabilityException('VK Music');
    }
  }
}
