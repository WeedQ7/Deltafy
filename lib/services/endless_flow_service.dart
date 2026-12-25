import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/soundcloud_service.dart';

/// «Моя Волна» — auto-fills the queue so music never stops.
///
/// When the active track starts playing and fewer than [threshold] tracks
/// remain ahead in the queue, the service searches SoundCloud for the
/// artist (a cheap, honest «similar» signal — no fake genre tags),
/// de-duplicates against the queue/history, and enqueues up to
/// [_maxSimilarTracks] tracks. All failures are swallowed — the flow is
/// best-effort and must never block playback.
class EndlessFlowService extends ChangeNotifier {
  EndlessFlowService({
    required SoundCloudService soundCloud,
    this.threshold = 2,
  }) : _soundCloud = soundCloud;

  final SoundCloudService _soundCloud;

  /// Triggers replenish when fewer than this many tracks are ahead.
  final int threshold;

  /// Cap on auto-enqueued tracks per replenish pass.
  static const int _maxSimilarTracks = 8;
  static const Duration _cooldown = Duration(seconds: 8);

  bool enabled = false;
  bool _loading = false;
  bool get loading => _loading;

  String? _lastArtist;
  DateTime? _lastRun;

  /// Fire from the player when a track starts. Returns immediately —
  /// the actual fetch runs in the background.
  void trackStarted(Track track, List<Track> queue, int currentIndex,
      List<Track> history, void Function(Track track) enqueue) {
    if (!enabled) return;
    final remaining = queue.length - (currentIndex + 1);
    if (remaining >= threshold) return;

    // Debounce repeated triggers in a burst (e.g. quick next/skip).
    final now = DateTime.now();
    if (_lastRun != null && now.difference(_lastRun!) < _cooldown) return;
    _lastRun = now;

    final artist = track.artist.trim();
    if (artist.isEmpty || artist == _lastArtist) return;
    _lastArtist = artist;

    unawaited(_replenish(artist, queue, history, enqueue));
  }

  Future<void> _replenish(
    String artist,
    List<Track> queue,
    List<Track> history,
    void Function(Track track) enqueue,
  ) async {
    _loading = true;
    notifyListeners();
    try {
      final results = await _soundCloud.search(artist).timeout(
        const Duration(seconds: 5),
        onTimeout: () => const <Track>[],
      );
      final existing = <String>{
        for (final t in queue) t.id,
        for (final t in history) t.id,
      };
      var added = 0;
      for (final track in results) {
        if (added >= _maxSimilarTracks) break;
        if (existing.contains(track.id)) continue;
        existing.add(track.id);
        enqueue(track);
        added++;
      }
    } catch (_) {
      // Flow is best-effort — failures are invisible by design.
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void toggle() {
    enabled = !enabled;
    _lastArtist = null;
    _lastRun = null;
    notifyListeners();
  }
}
