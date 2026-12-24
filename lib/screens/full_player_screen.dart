import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/utils/format.dart';
import 'package:delta_sound/widgets/cover.dart';
import 'package:delta_sound/widgets/play_pause_button.dart';
import 'package:delta_sound/widgets/seek_bar.dart';

/// Full-screen now-playing view with a large square cover and a scrub slider.
class FullPlayerScreen extends StatelessWidget {
  const FullPlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final track = player.currentTrack;

    if (track == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: Text('Nothing playing')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Now Playing'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const SizedBox(height: 16),
            AspectRatio(
              aspectRatio: 1,
              child: Cover(
                url: track.displayArtwork,
                size: double.infinity,
                radius: 12,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _FullProgress(),
            const SizedBox(height: 12),
            const PlayPauseButton(size: 64, iconSize: 36),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

/// Scrub slider with live thumb tracking and time labels.
class _FullProgress extends StatefulWidget {
  const _FullProgress();

  @override
  State<_FullProgress> createState() => _FullProgressState();
}

class _FullProgressState extends State<_FullProgress> {
  Duration? _drag;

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
            final live = _drag ?? posSnap.data ?? Duration.zero;
            return Column(
              children: [
                SeekBar(
                  duration: duration,
                  position: live,
                  onChanged: (d) => setState(() => _drag = d),
                  onChangeEnd: (d) {
                    _drag = null;
                    player.seek(d);
                  },
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formatDuration(live),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        formatDuration(duration),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
