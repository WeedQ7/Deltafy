import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/screens/full_player_screen.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/widgets/cover.dart';
import 'package:delta_sound/widgets/play_pause_button.dart';

/// Bottom mini-player, exactly 56px tall, shown whenever a track is loaded.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final track = player.currentTrack;
    if (track == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const FullPlayerScreen()),
      ),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: const Border(top: BorderSide(color: Colors.white10)),
        ),
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  Cover(url: track.displayArtwork, size: 40, radius: 4),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Opaque no-op wrapper so the play/pause tap does NOT
                  // also fire the container's onTap (which opens the player).
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {},
                    child: const PlayPauseButton(size: 36, iconSize: 20),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
            const _MiniProgress(),
          ],
        ),
      ),
    );
  }
}

/// Thin 2px progress line driven by the player's position stream.
class _MiniProgress extends StatelessWidget {
  const _MiniProgress();

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();

    return StreamBuilder<Duration?>(
      stream: player.durationStream,
      builder: (context, durSnap) {
        final duration = durSnap.data ?? Duration.zero;
        return StreamBuilder<Duration>(
          stream: player.positionStream,
          builder: (context, posSnap) {
            final position = posSnap.data ?? Duration.zero;
            final ratio = duration.inMilliseconds > 0
                ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
                : 0.0;
            return SizedBox(
              height: 2,
              child: LinearProgressIndicator(
                value: ratio,
                backgroundColor: Colors.white12,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            );
          },
        );
      },
    );
  }
}
