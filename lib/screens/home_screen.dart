import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/services/search_session.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/utils/format.dart';
import 'package:delta_sound/widgets/cover.dart';
import 'package:delta_sound/widgets/wave_button.dart';
import 'package:delta_sound/widgets/track_grid_card.dart';

/// Home tab: hero banner + category grid (4 in a row) + recent tracks.
///
/// All of this renders instantly from session state — it never waits for
/// the network, and the app still looks complete offline.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenSearch,
    required this.onOpenLibrary,
    required this.onOpenSettings,
  });

  final VoidCallback onOpenSearch;
  final VoidCallback onOpenLibrary;
  final VoidCallback onOpenSettings;

  static const _heroCategories = <({String title, String subtitle, IconData icon, Color color, String query})>[
    (
      title: 'Для вас',
      subtitle: 'Только музыка',
      icon: Icons.favorite_rounded,
      color: Color(0xFF1F3A2A),
      query: 'indie',
    ),
    (
      title: 'Открытия',
      subtitle: 'Новые звуки',
      icon: Icons.auto_awesome,
      color: Color(0xFF24303F),
      query: 'new music',
    ),
    (
      title: 'Новые имена',
      subtitle: 'Свежие исполнители',
      icon: Icons.person_add_alt_1_rounded,
      color: Color(0xFF2B2340),
      query: 'new artists',
    ),
    (
      title: 'Вкус по трекам',
      subtitle: 'Из последних ваших',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFF3A2418),
      query: 'ambient',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final search = context.watch<SearchSession>();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Hero(
            player: player,
            onPlay: () {
              final history = player.history;
              if (history.isEmpty) {
                onOpenSearch();
                return;
              }
              player.playTrack(history.first, queue: history);
            },
            onSettings: onOpenSettings,
          ),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 4,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.35,
            children: [
              for (final c in _heroCategories)
                TrackGridCard(
                  title: c.title,
                  subtitle: c.subtitle,
                  icon: c.icon,
                  color: c.color,
                  onTap: () {
                    search.run(c.query);
                    onOpenSearch();
                  },
                ),
            ],
          ),
          const SizedBox(height: 22),
          _RecentSection(player: player, onOpenLibrary: onOpenLibrary),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.player,
    required this.onPlay,
    required this.onSettings,
  });

  final PlayerService player;
  final VoidCallback onPlay;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E2A1A),
            Color(0xFF101C16),
            Color(0xFF0C0C0E),
          ],
          stops: [0.0, 0.55, 1.0],
        ),
        border: Border.all(color: AppColors.tileBorder),
      ),
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Мой вкус',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Песни для вашего вечера',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    height: 1.18,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Ночная линия из SoundCloud',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const WaveButton(size: 42),
              const SizedBox(height: 10),
              _Actions(onPlay: onPlay, onSettings: onSettings),
            ],
          ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.onPlay, required this.onSettings});

  final VoidCallback onPlay;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onPlay,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.play_arrow, color: Colors.black, size: 18),
                    SizedBox(width: 6),
                    Text(
                      'Слушать',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton.filledTonal(
            tooltip: 'Настройки микса',
            onPressed: onSettings,
            icon: const Icon(Icons.tune_rounded, size: 18),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFF1E1E24),
              foregroundColor: Colors.white,
              fixedSize: const Size(40, 40),
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentSection extends StatelessWidget {
  const _RecentSection({
    required this.player,
    required this.onOpenLibrary,
  });

  final PlayerService player;
  final VoidCallback onOpenLibrary;

  @override
  Widget build(BuildContext context) {
    final history = player.history;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Недавнее',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: onOpenLibrary,
              child: const Text('Медиатека',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (history.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.tile,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.tileBorder),
            ),
            child: const Text(
              'Здесь появятся последние воспроизведённые треки.\nНачните с поиска — звук появится в очереди.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          )
        else
          SizedBox(
            height: 172,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: history.take(10).length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final track = history[i];
                return _RecentCard(
                  track: track,
                  onTap: () => player.playTrack(track, queue: history),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _RecentCard extends StatelessWidget {
  const _RecentCard({required this.track, required this.onTap});

  final Track track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 150,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Cover(
                url: track.displayArtwork,
                size: double.infinity,
                radius: 10,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  formatDuration(Duration(milliseconds: track.durationMs)),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.play_arrow,
                    size: 14, color: AppColors.textSecondary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
