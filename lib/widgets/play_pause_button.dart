import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// Circular green play/pause control bound to the [PlayerService].
class PlayPauseButton extends StatelessWidget {
  const PlayPauseButton({
    super.key,
    this.size = 56,
    this.iconSize = 32,
  });

  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final playing = player.isPlaying;
    final buffering = player.isBuffering;

    return Material(
      color: AppColors.primary,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          if (player.currentTrack == null) return;
          player.togglePlay();
        },
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: buffering
                ? SizedBox(
                    width: iconSize,
                    height: iconSize,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black,
                    ),
                  )
                : Icon(
                    playing ? Icons.pause : Icons.play_arrow,
                    color: Colors.black,
                    size: iconSize,
                  ),
          ),
        ),
      ),
    );
  }
}
