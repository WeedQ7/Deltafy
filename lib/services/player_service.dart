import 'dart:async';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/soundcloud_service.dart';
import 'package:delta_sound/services/youtube_service.dart';

/// App-wide audio player.
///
/// Wraps `just_audio` + `audio_session`, exposes a tiny reactive surface
/// (current track, playing state, buffering, position/duration streams) and
/// guarantees a non-null stream URL before playback starts.
class PlayerService extends ChangeNotifier {
  PlayerService({SoundCloudService? soundCloud, YouTubeService? youtube})
      : _soundCloud = soundCloud ?? SoundCloudService(),
        _youtube = youtube ?? YouTubeService();

  final SoundCloudService _soundCloud;
  final YouTubeService _youtube;
  final AudioPlayer _player = AudioPlayer();
  AudioSession? _session;

  Track? _currentTrack;
  bool _isBuffering = false;
  String? _error;

  Track? get currentTrack => _currentTrack;
  bool get isPlaying => _player.playing;
  bool get isBuffering => _isBuffering;
  String? get error => _error;

  AudioPlayer get player => _player;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Duration? get duration => _player.duration;

  Future<void> init() async {
    try {
      _session = await AudioSession.instance;
      // Configure as a music session so iOS/Web behave like a media player.
      await _session?.configure(const AudioSessionConfiguration.music());
    } catch (_) {
      // audio_session may be limited on some platforms; ignore.
    }

    // Note: just_audio 0.10 moved playback errors to errorStream (the old
    // playbackEventStream onError no longer fires).
    _player.playerStateStream.listen((state) {
      _isBuffering = state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;
      notifyListeners();
    });

    _player.errorStream.listen((error) {
      _error = error.toString();
      notifyListeners();
    });
  }

  /// Plays [track]. If it is already the current track, toggles play/pause.
  Future<void> playTrack(Track track) async {
    try {
      _error = null;

      if (_currentTrack?.id == track.id) {
        await togglePlay();
        return;
      }

      _currentTrack = track;
      _isBuffering = true;
      notifyListeners();

      final streamUrl = track.isYouTube
          ? await _youtube.resolveStreamUrl(track) ?? ''
          : await _soundCloud.resolveStreamUrl(track);
      // Defensive: never feed a null/empty URI to just_audio.
      if (streamUrl.isEmpty) {
        throw const SoundCloudException('Empty stream URL.');
      }

      // Activate the audio session (required on iOS/Web before playback).
      try {
        await _session?.setActive(true);
      } catch (_) {}

      await _player.setUrl(streamUrl, preload: true);
      await _player.play();
    } catch (e) {
      _error = 'Не удалось воспроизвести трек. Попробуйте другой трек или проверьте сеть';
      _isBuffering = false;
      notifyListeners();
    }
  }

  Future<void> togglePlay() async {
    if (_currentTrack == null) return;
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
    _currentTrack = null;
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
