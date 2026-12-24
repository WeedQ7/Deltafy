import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/services/search_session.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/widgets/track_grid_card.dart';
import 'package:delta_sound/widgets/cover.dart';

/// Home tab: hero banner + category grid + recent tracks.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenSearch,
    required this.onNavigateLibrary,
  });

  final VoidCallback onOpenSearch;
  final VoidCallback onNavigateLibrary;

  static const _heroCategories = <({String title, String subtitle, IconData icon, Color color, String query})>[
    (
      title: 'Для вас',
      subtitle: 'Свежие треки из SoundCloud',
      icon: Icons.favorite_rounded,
      color: Color(0xFF3D2A14),
      query: 'indie',
    ),
    (
      title: 'Открытия',
      subtitle: 'Новые звуки',
      icon: Icons.auto_awesome,
      color: Color(0xFF1F2A44),
      query: 'new music',
    ),
    (
      title: 'Новые имена',
      subtitle: 'Свежие исполнители',
      icon: Icons.person_add_alt_1_rounded,
      color: Color(0xFF173524),
      query: 'new artists',
    ),
    (
      title: 'Вкус по трекам',
      subtitle: 'Из последних ваших',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFF3A1F2B),
      query: 'ambient',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final search = context.watch<SearchSession>();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Hero(player: player, onOpenSearch: onOpenSearch),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.55,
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
          _RecentSection(player: player, onOpenLibrary: onNavigateLibrary),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.player, required this.onOpenSearch});

  final PlayerService player;
  final VoidCallback onOpenSearch;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E2A1A), Color(0xFF10201A), Color(0xFF0E0E10)],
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: const Text(
                    'Мой вкус',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      letterSpacing: 0.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Песни для вашего вечера',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Ночная линия из SoundCloud',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          _ListenButton(
            onPressed: () {
              final history = player.history;
              if (history.isEmpty) {
                onOpenSearch();
                return;
              }
              player.playTrack(history.first, queue: history);
            },
          ),
        ],
      ),
    );
  }
}

class _ListenButton extends StatelessWidget {
  const _ListenButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                fontSize: 17,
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
        const SizedBox(height: 10),
        if (history.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.tile,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.tileBorder),
            ),
            child: const Text(
              'Здесь появятся последние воспроизведённые треки.\nНачните с поиска — звука появится в разделе недавнего.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          )
        else
          SizedBox(
            height: 178,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: history.take(8).length,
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
        width: 148,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Cover(url: track.displayArtwork, size: double.infinity, radius: 10),
            ),
            const SizedBox(height: 8),
            Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(
              track.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
