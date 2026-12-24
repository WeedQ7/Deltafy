import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/services/search_session.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/widgets/cover.dart';
import 'package:delta_sound/widgets/equalizer_indicator.dart';

/// Minimalist track row: 48x48 cover, bold title, grey artist, eq indicator.
class TrackListItem extends StatelessWidget {
  const TrackListItem({
    super.key,
    required this.track,
    this.compact = false,
  });

  final Track track;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final search = context.watch<SearchSession>();
    final isCurrent = player.currentTrack?.id == track.id;
    final playing = isCurrent && player.isPlaying;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      minVerticalPadding: 4,
      leading: Cover(url: track.displayArtwork, size: 48, radius: 6),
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
      trailing: playing
          ? const EqualizerIndicator(size: 18)
          : Icon(
              Icons.play_arrow,
              color: isCurrent
                  ? AppColors.primary
                  : AppColors.textMuted,
            ),
      selected: isCurrent,
      selectedTileColor: AppColors.tile,
      selectedColor: Colors.white,
      onTap: () => player.playTrack(track, queue: search.tracks),
    );
  }
}
