import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/widgets/cover.dart';

/// Small red pill marking a YouTube-sourced track (playback requires a
/// configured stream extractor — see AppConfig.youtubeExtractorUrl).
class _YouTubeBadge extends StatelessWidget {
  const _YouTubeBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFF0000),
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.play_arrow, size: 12, color: Colors.white),
          Text(
            'YouTube',
            style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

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
      title: Row(
        children: [
          Expanded(
            child: Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
          if (track.isYouTube) const _YouTubeBadge(),
        ],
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
