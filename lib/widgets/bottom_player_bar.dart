import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/screens/full_player_screen.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/utils/format.dart';
import 'package:delta_sound/widgets/cover.dart';
import 'package:delta_sound/widgets/seek_bar.dart';
import 'package:delta_sound/widgets/speed_popup.dart';
import 'package:delta_sound/widgets/wave_button.dart';
import 'package:delta_sound/widgets/dsp_popup.dart';
import 'package:delta_sound/widgets/equalizer_indicator.dart';
import 'package:delta_sound/widgets/lyrics_panel.dart';

/// Bottom player bar — matte-dark blurred strip.
///
/// Left: cover + title/artist + add-to-queue + favorite.
/// Center: shuffle / prev / play / next / repeat + scrub bar with times.
/// Right: volume + speed popup + expand.
class BottomPlayerBar extends StatelessWidget {
  const BottomPlayerBar({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final track = player.currentTrack;

    return Container(
      height: 82,
      decoration: BoxDecoration(
        color: const Color(0xE00E0E10),
        border: const Border(top: BorderSide(color: Color.fromRGBO(255, 255, 255, 0.08))),
      ),
      child: Row(
        children: [
          _LeftCluster(track: track, player: player),
          Expanded(
            child: Center(
              child: _CenterCluster(track: track, player: player),
            ),
          ),
          _RightCluster(player: player),
        ],
      ),
    );
  }
}

class _LeftCluster extends StatelessWidget {
  const _LeftCluster({required this.track, required this.player});

  final Track? track;
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final currentTrack = track;
    return SizedBox(
      width: 320,
      child: Padding(
        padding: const EdgeInsets.only(left: 14, right: 10),
        child: Row(
          children: [
            Cover(url: currentTrack != null ? currentTrack.displayArtwork : '', size: 52, radius: 8),
            const SizedBox(width: 12),
            Expanded(
              child: currentTrack != null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                currentTrack?.title ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (player.isPlaying)
                              const EqualizerIndicator(size: 14),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          currentTrack?.artist ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    )
                  : const Text(
                      'Ничего не играет',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
            ),
            const SizedBox(width: 6),
            if (currentTrack != null)
              _IconToolButton(
                icon: Icons.lyrics,
                tooltip: 'Тексты песни',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LyricsPanel()),
                ),
              ),
            if (currentTrack != null) ...[
              _ActionButton(
                icon: Icons.add,
                tooltip: 'Добавить в очередь',
                onTap: () => _addToQueue(context, player, currentTrack!),
              ),
              _ActionButton(
                icon: player.isFavorite(currentTrack!)
                    ? Icons.favorite
                    : Icons.favorite_border,
                tooltip: player.isFavorite(currentTrack!)
                    ? 'Убрать из «Любимых»'
                    : 'В «Любимые»',
                active: player.isFavorite(currentTrack!),
                onTap: () => player.toggleFavorite(currentTrack!),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _addToQueue(BuildContext context, PlayerService player, Track track) {
    if (player.queue.contains(track)) {
      _showSnack(context, 'Уже в очереди');
      return;
    }
    player.enqueue(track);
    _showSnack(context, 'Добавлено в очередь');
  }

  void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 1)),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 18, color: active ? AppColors.primary : AppColors.textSecondary),
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      onPressed: onTap,
    );
  }
}


class _IconToolButton extends StatelessWidget {
  const _IconToolButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 17, color: AppColors.textSecondary),
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      onPressed: onTap,
    );
  }
}

class _CenterCluster extends StatelessWidget {
  const _CenterCluster({required this.track, required this.player});

  final Track? track;
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final enabled = track != null;
    return SizedBox(
      width: 500,
      height: 68,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _SmallButton(
                icon: Icons.shuffle,
                active: player.shuffle,
                tooltip: 'Перемешать',
                enabled: enabled,
                onTap: () => player.toggleShuffle(),
              ),
              const SizedBox(width: 16),
              _SmallButton(
                icon: Icons.skip_previous,
                enabled: enabled,
                tooltip: 'Назад',
                onTap: () => player.previous(),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 34,
                height: 34,
                child: Opacity(
                  opacity: enabled ? 1 : 0.3,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: enabled ? () => player.togglePlay() : null,
                    child: Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                      child: Icon(
                        player.isPlaying ? Icons.pause : Icons.play_arrow,
                        color: Colors.black,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _SmallButton(
                icon: Icons.skip_next,
                enabled: enabled,
                tooltip: 'Вперёд',
                onTap: () => player.next(),
              ),
              const SizedBox(width: 16),
              _SmallButton(
                icon: Icons.repeat,
                active: player.repeat,
                tooltip: 'Повтор',
                enabled: enabled,
                onTap: () => player.toggleRepeat(),
              ),
            ],
          ),
          enabled
              ? const _ScrubBar()
              : const SizedBox(height: 18),
        ],
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.icon,
    required this.onTap,
    this.active = false,
    this.enabled = true,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final bool active;
  final bool enabled;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.3,
      child: IconButton(
        icon: Icon(icon, size: 19, color: active ? AppColors.primary : Colors.white),
        tooltip: tooltip,
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        onPressed: enabled ? onTap : null,
      ),
    );
  }
}

class _ScrubBar extends StatefulWidget {
  const _ScrubBar();

  @override
  State<_ScrubBar> createState() => _ScrubBarState();
}

class _ScrubBarState extends State<_ScrubBar> {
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
            return Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    formatDuration(live),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  child: SeekBar(
                    duration: duration,
                    position: live,
                    onChanged: (d) => setState(() => _drag = d),
                    onChangeEnd: (d) {
                      _drag = null;
                      player.seek(d);
                    },
                  ),
                ),
                SizedBox(
                  width: 34,
                  child: Text(
                    formatDuration(duration),
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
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

class _RightCluster extends StatelessWidget {
  const _RightCluster({required this.player});

  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          player.volume <= 0.0
              ? Icons.volume_off
              : player.volume < 0.5
                  ? Icons.volume_down
                  : Icons.volume_up,
          size: 18,
          color: AppColors.textSecondary,
        ),
        SizedBox(
          width: 100,
          child: Slider(
            value: player.volume.clamp(0.0, 1.0),
            min: 0,
            max: 1,
            onChanged: (v) => player.setVolume(v),
          ),
        ),
        const SizedBox(width: 12),
        const SpeedPopup(iconSize: 19),
        const SizedBox(width: 6),
        const DsPPopup(iconSize: 19),
        const SizedBox(width: 6),
        const WaveButton(size: 36),
        const SizedBox(width: 6),
        IconButton(
          icon: const Icon(Icons.fullscreen, size: 17),
          tooltip: 'Развернуть',
          constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const FullPlayerScreen()),
          ),
        ),
        const SizedBox(width: 10),
      ],
    );
  }
}
