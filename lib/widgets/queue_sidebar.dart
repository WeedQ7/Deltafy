import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/utils/format.dart';
import 'package:delta_sound/widgets/cover.dart';
import 'package:delta_sound/widgets/equalizer_indicator.dart';
import 'package:delta_sound/services/dsp_service.dart';

/// Right queue sidebar — 270px wide glass card.
class QueueSidebar extends StatelessWidget {
  const QueueSidebar({super.key});

  static const double width = 280;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final queue = player.queue;
    final currentIndex = player.currentIndex;

    return Container(
      width: width,
      margin: const EdgeInsets.only(right: 12, top: 16, bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.tile,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.tileBorder),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Icon(Icons.queue_music_rounded,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Очередь воспроизведения',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${queue.length}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 10),
                if (queue.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear_all_rounded,
                        size: 16, color: AppColors.textSecondary),
                    tooltip: 'Очистить очередь',
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => player.clearQueue(),
                  ),
              ],
            ),
          ),
          Container(height: 1, color: AppColors.tileBorder),
          // Queue list
          Expanded(
            child: queue.isEmpty
                ? const _EmptyQueue()
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: queue.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 2),
                    itemBuilder: (context, index) {
                      final track = queue[index];
                      final isCurrent = index == currentIndex;
                      final playing = isCurrent && player.isPlaying;
                      return _QueueItem(
                        track: track,
                        isCurrent: isCurrent,
                        isPlaying: playing,
                        onTap: () => player.playTrack(track),
                      );
                    },
                  ),
          ),
          // Bottom: preset cycle + shuffle
          Container(height: 1, color: AppColors.tileBorder),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: _CycleSpeedButton(player: player),
                ),
                const SizedBox(width: 8),
                _ShuffleButton(
                  shuffle: player.shuffle,
                  onTap: () => player.toggleShuffle(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// DSP preset cycle button — cycles the WORKING presets
/// (Normal → Slowed+Reverb → Nightcore). Unsupported presets live in the
/// DSP popup in the bottom bar.
class _CycleSpeedButton extends StatelessWidget {
  const _CycleSpeedButton({required this.player});

  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<DsPService>();
    final preset = settings.current;
    return InkWell(
      onTap: () {
        final working = DsPPreset.values
            .where((p) => !p.unsupported)
            .toList();
        final i = working.indexOf(preset);
        final next = working[(i + 1) % working.length];
        settings.apply(next);
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 34,
        decoration: BoxDecoration(
          color: preset != DsPPreset.normal
              ? AppColors.primary.withValues(alpha: 0.18)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: preset != DsPPreset.normal
                ? AppColors.primary.withValues(alpha: 0.4)
                : AppColors.tileBorder,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.waves, size: 15,
                color: preset != DsPPreset.normal
                    ? AppColors.primary
                    : AppColors.textMuted),
            const SizedBox(width: 6),
            Text(
              preset.title,
              style: TextStyle(
                color: preset != DsPPreset.normal
                    ? AppColors.primary
                    : AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShuffleButton extends StatelessWidget {
  const _ShuffleButton({required this.shuffle, required this.onTap});

  final bool shuffle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 40,
        height: 34,
        decoration: BoxDecoration(
          color: shuffle ? AppColors.primary.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: shuffle
                ? AppColors.primary.withValues(alpha: 0.4)
                : AppColors.tileBorder,
          ),
        ),
        child: Icon(
          Icons.shuffle,
          size: 16,
          color: shuffle ? AppColors.primary : AppColors.textMuted,
        ),
      ),
    );
  }
}

class _QueueItem extends StatelessWidget {
  const _QueueItem({
    required this.track,
    required this.isCurrent,
    required this.isPlaying,
    required this.onTap,
  });

  final Track track;
  final bool isCurrent;
  final bool isPlaying;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: isCurrent ? AppColors.tileStrong : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isCurrent
                ? const Color.fromRGBO(255, 255, 255, 0.13)
                : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Cover(url: track.displayArtwork, size: 42, radius: 8),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isCurrent
                          ? Colors.white
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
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
            if (isPlaying)
              const EqualizerIndicator(size: 18)
            else
              Text(
                formatDuration(Duration(milliseconds: track.durationMs)),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyQueue extends StatelessWidget {
  const _EmptyQueue();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.queue_music_rounded,
                size: 40, color: AppColors.textMuted),
            const SizedBox(height: 12),
            const Text(
              'Очередь пуста',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 4),
            const Text(
              'Выберите трек в поиске или в разделе «Недавнее»',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
