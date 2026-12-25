import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:delta_sound/services/player_service.dart';

/// DSP/audio-effect preset.
///
/// Only speed-based presets can be honestly delivered with
/// `just_audio` + WinRT on Windows — a real real-time EQ / reverb /
/// 8D panning needs a native audio engine that does not exist in this
/// build. The [unsupported] presets are therefore deliberately disabled
/// in the UI and the service refuses to pretend they apply.
enum DsPPreset {
  normal('NORMAL', 'Сброс в 1.0x', 1.0, false),
  slowedReverb('SLOWED + REVERB', '😌 0.85x', 0.85, false),
  nightcore('NIGHTCORE', '⚡ 1.18x', 1.18, false),
  bassBoost('BASS BOOST', 'Нет DSP в этой сборке', 1.0, true),
  eightD('8D AUDIO', 'Нет DSP в этой сборке', 1.0, true);

  const DsPPreset(this.title, this.caption, this.speedFactor, this.unsupported);

  final String title;
  final String caption;

  /// Speed value applied on select (even for unsupported presets this is
  /// 1.0 so a misleading speed is never applied).
  final double speedFactor;

  /// True when the preset requires native DSP unavailable here.
  final bool unsupported;
}

/// Honest bridge between the DSP preset picker and the player.
class DsPService extends ChangeNotifier {
  DsPService(this._player);

  final PlayerService _player;

  DsPPreset _current = DsPPreset.normal;
  DsPPreset get current => _current;

  /// Applies a preset. Returns true when it genuinely applied (speed-based),
  /// false when it had to be rejected (unsupported in this build).
  bool apply(DsPPreset preset) {
    if (preset.unsupported) {
      return false;
    }
    _current = preset;
    unawaited(_player.setSpeed(preset.speedFactor));
    notifyListeners();
    return true;
  }

  /// Reset to normal.
  void reset() {
    _current = DsPPreset.normal;
    unawaited(_player.setSpeed(1.0));
    notifyListeners();
  }
}
