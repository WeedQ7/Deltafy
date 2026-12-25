import 'dart:async';
import 'dart:math';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/soundcloud_service.dart';

/// App-wide audio player + shared playback queue.
///
/// Wraps `just_audio` + `audio_session`, and exposes the whole playback
/// surface to the UI: current track, queue navigation (next/previous/shuffle/
/// repeat), speed preset, volume, history, favorites, buffering/errors.
class PlayerService extends ChangeNotifier {
  PlayerService({SoundCloudService? soundCloud, Random? random})
      : _soundCloud = soundCloud ?? SoundCloudService(),
        _random = random ?? Random();

  final SoundCloudService _soundCloud;
  final Random _random;

  /// Fired (fire-and-forget) when a track starts loading/playing.
  /// Used by the "Моя Волна" auto-queue flow — set it after construction.
  void Function(Track track)? onTrackStarted;
  final AudioPlayer _player = AudioPlayer();
  AudioSession? _session;

  List<Track> _queue = const <Track>[];
  int? _currentIndex;
  bool _shuffle = false;
  bool _repeat = false;
  double _speed = 1.0;
  double _volume = 1.0;
  bool _isBuffering = false;
  String? _error;
  List<Track> _history = const <Track>[];
  final Set<String> _favoritesIds = <String>{};

  // ── Getters ──────────────────────────────────────────────────────────────

  AudioPlayer get player => _player;
  List<Track> get queue => _queue;
  int? get currentIndex => _currentIndex;

  Track? get currentTrack => _currentIndex != null &&
          _currentIndex! >= 0 &&
          _currentIndex! < _queue.length
      ? _queue[_currentIndex!]
      : null;

  bool get isPlaying => _player.playing;
  bool get isBuffering => _isBuffering;
  String? get error => _error;

  bool get shuffle => _shuffle;
  bool get repeat => _repeat;
  double get speed => _speed;
  double get volume => _volume;

  /// Recently played tracks (the most recently played first).
  List<Track> get history => _history;
  Set<String> get favoritesIds => Set.unmodifiable(_favoritesIds);

  bool isFavorite(Track track) => _favoritesIds.contains(track.id);

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Duration? get duration => _player.duration;
  Duration get position => _player.position;

  // ── Lifecycle ────────────────────────────────────────────────────────────

  Future<void> init() async {
    try {
      _session = await AudioSession.instance;
      await _session?.configure(const AudioSessionConfiguration.music());
    } catch (_) {
      // audio_session may be limited on some platforms; ignore.
    }

    _player.playerStateStream.listen((state) {
      _isBuffering =
          state.processingState == ProcessingState.loading ||
              state.processingState == ProcessingState.buffering;
      if (state.processingState == ProcessingState.completed) {
        _autoAdvance();
      }
      notifyListeners();
    });

    // Note: just_audio 0.10 reports playback errors via errorStream.
    _player.errorStream.listen((err) {
      _isBuffering = false;
      _error =
          'Не удалось воспроизвести трек. Попробуйте другой трек или проверьте сеть';
      notifyListeners();
    });
  }

  void _autoAdvance() {
    if (_repeat) {
      _seekAndPlay(Duration.zero);
      return;
    }
    final nextIdx = _currentIndex == null ? null : _currentIndex! + 1;
    if (_currentIndex != null && nextIdx != null && nextIdx < _queue.length) {
      next();
    } else {
      // End of queue, repeat off — stop cleanly.
      _player.stop();
      notifyListeners();
    }
  }

  Future<void> _seekAndPlay(Duration pos) async {
    try {
      await _player.seek(pos);
      await _player.play();
    } catch (_) {}
  }

  // ── Playback ─────────────────────────────────────────────────────────────

  /// Plays [track]. When [queue] is provided it becomes the active queue
  /// with [track] at the given position (search results case).
  Future<void> playTrack(Track track, {List<Track>? queue}) async {
    final previouslyCurrentId = currentTrack?.id;

    if (queue != null) {
      _queue = queue;
      final idx = _queue.indexOf(track);
      _currentIndex = idx < 0 ? 0 : idx;
    } else {
      final idx = _queue.indexOf(track);
      if (idx < 0) {
        _queue = [track];
        _currentIndex = 0;
      } else {
        _currentIndex = idx;
      }
    }

    // Same track tapped again → toggle play/pause.
    if (previouslyCurrentId == track.id) {
      await togglePlay();
      return;
    }

    await _loadAndPlay(_queue[_currentIndex!]);
  }

  Future<void> _loadAndPlay(Track track) async {
    _error = null;
    _isBuffering = true;
    _pushHistory(track);
    notifyListeners();

    // Candidate client IDs, in preference order (live + active + static).
    final candidates = await _soundCloud.orderedCandidates();
    Object? lastError;
    try {
      for (final clientId in candidates) {
        try {
          final url = _soundCloud.buildStreamUrl(track, clientId);
          // Hard budget: never let a hung stream block the UI; fall through
          // to the next candidate (or a friendly error) instead.
          await _player
              .setUrl(url, preload: true)
              .timeout(const Duration(seconds: 5));
          // Keep speed/volume across tracks.
          await _player.setSpeed(_speed).timeout(const Duration(seconds: 3));
          await _player.setVolume(_volume).timeout(const Duration(seconds: 3));
          // Fire-and-forget — awaiting play() would block the UI until the
          // track ends (just_audio completes that future on playback end).
          _player.play();
          try {
            onTrackStarted?.call(_queue[_currentIndex!]);
          } catch (_) {}
          return;
        } on Object catch (e) {
          // Stream is dead for this key — mark it unusable and try the next.
          _soundCloud.markClientIdUnusable(clientId);
          lastError = e;
        }
      }
      throw lastError ?? const SoundCloudException('All client IDs failed.');
    } catch (_) {
      _isBuffering = false;
      _error =
          'Не удалось воспроизвести трек. Попробуйте другой трек или проверьте сеть';
    } finally {
      _isBuffering = false;
      notifyListeners();
    }
  }

  Future<void> togglePlay() async {
    if (currentTrack == null) return;
    if (_player.playing) {
      await _player.pause();
    } else {
      try {
        await _session?.setActive(true);
      } catch (_) {}
      await _player.play();
    }
    notifyListeners();
  }

  Future<void> seek(Duration position) async {
    await _player.seek(position);
    notifyListeners();
  }

  Future<void> next() async {
    if (_queue.isEmpty || _currentIndex == null) return;
    int target;
    if (_shuffle && _queue.length > 1) {
      int n;
      do {
        n = _random.nextInt(_queue.length);
      } while (n == _currentIndex);
      target = n;
    } else {
      target = (_currentIndex! + 1) % _queue.length;
    }
    _currentIndex = target;
    await _loadAndPlay(_queue[target]);
  }

  Future<void> previous() async {
    if (_queue.isEmpty || _currentIndex == null) return;
    if (_player.position > const Duration(seconds: 3)) {
      await _player.seek(Duration.zero);
      notifyListeners();
      return;
    }
    final target =
        _currentIndex! <= 0 ? _queue.length - 1 : _currentIndex! - 1;
    _currentIndex = target;
    await _loadAndPlay(_queue[target]);
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  void toggleRepeat() {
    _repeat = !_repeat;
    notifyListeners();
  }

  Future<void> setSpeed(double value) async {
    _speed = value.clamp(0.3, 2.0);
    try {
      await _player.setSpeed(_speed);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    try {
      await _player.setVolume(_volume);
    } catch (_) {}
    notifyListeners();
  }

  /// Adds [track] to the end of the active queue when it is not already
  /// there. Shown as a snackbar confirmation by the caller.
  void enqueue(Track track) {
    if (_queue.contains(track)) return;
    _queue = [..._queue, track];
    notifyListeners();
  }

  void toggleFavorite(Track track) {
    if (!_favoritesIds.remove(track.id)) _favoritesIds.add(track.id);
    notifyListeners();
  }

  void _pushHistory(Track track) {
    _history.removeWhere((t) => t.id == track.id);
    _history = [track, ..._history].take(15).toList();
  }

  /// Clears the whole queue and stops playback (the queue is empty).
  Future<void> clearQueue() async {
    _queue = const <Track>[];
    _currentIndex = null;
    try {
      await _player.stop();
    } catch (_) {}
    _error = null;
    notifyListeners();
  }

  /// Clears the last playback error without logging the player out —
  /// safe to call from a UI listener that reacts to [error].
  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<void> stop() async {
    await _player.stop();
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _player.dispose();
    // Shared services are owned by the app-root providers and disposed there.
    super.dispose();
  }
}
