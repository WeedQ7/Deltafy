import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/services/search_session.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// Library tab: tab section (Все / Плейлисты / Альбомы / Исполнители) + tiles.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.onOpenSearch});

  final VoidCallback onOpenSearch;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _tab = 0;

  static const _tabs = ['Все', 'Плейлисты', 'Альбомы', 'Исполнители'];

  static const _albums = ['archive', 'dear', 'sad', 'plugg'];

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();

    final favorites = player.history.where((t) => player.isFavorite(t)).toList();

    // Unique artists across the queue + history (most recent first).
    final artists = <String>[];
    for (final t in [...player.queue, ...player.history]) {
      if (!artists.contains(t.artist)) artists.add(t.artist);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Медиатека',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < _tabs.length; i++) ...[
                _TabChip(
                  label: _tabs[i],
                  selected: _tab == i,
                  onTap: () => setState(() => _tab = i),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_tab == 0 || _tab == 1) ...[
                  Row(
                    children: [
                      Expanded(
                        child: _BigTile(
                          icon: Icons.favorite,
                          iconColor: const Color(0xFFFF5A5A),
                          title: 'Любимые',
                          subtitle: favorites.isEmpty
                              ? 'Пока пусто'
                              : '${favorites.length} треков',
                          onTap: () {
                            if (favorites.isEmpty) {
                              _snack(
                                context,
                                'Пока пусто — нажмите ❤️ на трек в плеере',
                              );
                              return;
                            }
                            player.playTrack(favorites.first, queue: favorites);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _BigTile(
                          icon: Icons.download,
                          iconColor: AppColors.primary,
                          title: 'Скачанные',
                          subtitle: 'Загрузка',
                          onTap: () => _snack(
                            context,
                            'Скачанные песни недоступны в этой сборке',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (_tab == 0 || _tab == 1 || _tab == 2) ...[
                  if (_tab == 0 || _tab == 1) const SizedBox(height: 16),
                  const _SectionHeader('Альбомы'),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 4,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 1.15,
                    children: [
                      for (final a in _albums)
                        _AlbumTile(
                          name: a,
                          onTap: () {
                            context.read<SearchSession>().run(a);
                            widget.onOpenSearch();
                          },
                        ),
                    ],
                  ),
                ],
                if (_tab == 0 || _tab == 3) ...[
                  const SizedBox(height: 20),
                  const _SectionHeader('Исполнители'),
                  const SizedBox(height: 10),
                  if (artists.isEmpty)
                    const Text(
                      'Пока нет исполнителей — воспроизведите трек, чтобы увидеть их здесь.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    )
                  else
                    ...artists.take(10).map((artist) => _ArtistRow(
                          artist: artist,
                          onTap: () {
                            context.read<SearchSession>().run(artist);
                            widget.onOpenSearch();
                          },
                        )),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.tile,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? Colors.transparent : AppColors.tileBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.black : AppColors.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _BigTile extends StatelessWidget {
  const _BigTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 96,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.tileBorder),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 30, color: iconColor),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _AlbumTile extends StatelessWidget {
  const _AlbumTile({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.tileBorder),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              alignment: Alignment.center,
              child: Icon(Icons.album_rounded, size: 34,
                  color: AppColors.textMuted),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black.withValues(alpha: 0.9), Colors.transparent],
                  ),
                  borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(12), bottomRight: Radius.circular(12)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_forward, size: 14, color: Colors.white70),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArtistRow extends StatelessWidget {
  const _ArtistRow({required this.artist, required this.onTap});

  final String artist;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.surfaceHighlight,
              child: Icon(Icons.person, size: 18, color: AppColors.textSecondary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward, size: 16, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
