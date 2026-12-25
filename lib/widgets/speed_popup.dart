import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// Playback speed presets.
enum SpeedPreset {
  defaultPreset(1.0, 'Default', '1.0x — normal'),
  slowed(0.85, 'Slowed', '🌙 0.85x — atmospheric'),
  speed(1.15, 'Speed', '⚡ 1.15x — uptempo');

  const SpeedPreset(this.factor, this.title, this.caption);

  final double factor;
  final String title;
  final String caption;
}

/// Speed control button — opens a menu with the three presets.
/// Selecting one applies it via `just_audio setSpeed`.
class SpeedPopup extends StatelessWidget {
  const SpeedPopup({super.key, this.iconSize = 18});

  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final current = _presetFor(player.speed);

    return PopupMenuButton<SpeedPreset>(
      icon: const Icon(Icons.speed, size: 18),
      tooltip: 'Скорость воспроизведения',
      color: const Color(0xFF1E1E24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color.fromRGBO(255, 255, 255, 0.08)),
      ),
      elevation: 10,
      onSelected: (preset) => player.setSpeed(preset.factor),
      itemBuilder: (context) => SpeedPreset.values.map((p) {
        final selected = current == p;
        return PopupMenuItem<SpeedPreset>(
          value: p,
          height: 52,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${p.title} (${_formatFactor(p.factor)}x)',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      p.caption,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Icon(Icons.check, color: AppColors.primary, size: 16),
            ],
          ),
        );
      }).toList(),
    );
  }

  static String _formatFactor(double f) {
    if (f == 1.0) return '1.0';
    return f.toString();
  }

  SpeedPreset _presetFor(double speed) {
    for (final p in SpeedPreset.values) {
      if ((speed - p.factor).abs() < 0.01) return p;
    }
    return SpeedPreset.defaultPreset;
  }
}

/// Label shown next to the queue preset button.
String currentSpeedLabel(PlayerService player) {
  for (final p in SpeedPreset.values) {
    if ((player.speed - p.factor).abs() < 0.01) return p.title;
  }
  return 'Default';
}
