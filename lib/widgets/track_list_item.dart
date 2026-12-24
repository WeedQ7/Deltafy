import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/widgets/cover.dart';

/// Minimalist track row: 48x48 cover, bold title, grey artist, play affordance.
class TrackListItem extends StatelessWidget {
  const TrackListItem({super.key, required this.track});

  final Track track;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final isCurrent = player.currentTrack?.id == track.id;
    final playing = isCurrent && player.isPlaying;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Cover(url: track.displayArtwork, size: 48, radius: 4),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        track.artist,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
      trailing: Icon(
        playing ? Icons.equalizer : Icons.play_arrow,
        color: playing ? AppColors.primary : AppColors.textSecondary,
      ),
      onTap: () => player.playTrack(track),
    );
  }
}
