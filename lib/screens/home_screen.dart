import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/data/curated_tracks.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/services/search_session.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/utils/format.dart';
import 'package:delta_sound/widgets/cover.dart';
import 'package:delta_sound/widgets/wave_button.dart';
import 'package:delta_sound/widgets/track_grid_card.dart';

/// Home tab: hero banner + «Популярно сейчас» curated grid + category
/// grid + recent tracks.
///
/// All of this renders instantly from session state — it never waits for
/// the network, and the app still looks complete offline. The curated
/// section triggers a live SoundCloud search and plays the top result.
class HomeScreen extends StatefulWidget {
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

  /// The four curated genres shown in «Популярно сейчас».
  static List<CuratedTrack> get _popular => curatedTracks
      .where((t) => const {'phonk-1', 'drain-1', 'lofi-1', 'trap-1'}.contains(t.id))
      .toList();

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _playing = false;

  Future<void> _playCurated(CuratedTrack curated) async {
    // Honest playback path: search SoundCloud for the curated query and
    // play the top streamable result. Never blocks the UI — errors are
    // surfaced by the search session (friendly state, no crash).
    if (_playing) return;
    _playing = true;
    final search = context.read<SearchSession>();
    final player = context.read<PlayerService>();
    try {
      await search.run(curated.query);
      final tracks = search.tracks;
      if (!mounted) return;
      if (tracks.isNotEmpty) {
        player.playTrack(tracks.first, queue: tracks);
      }
    } catch (_) {
      // friendly state already shown by the search session
    } finally {
      _playing = false;
    }
  }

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
              // Hero Play starts the first curated track immediately.
              _playCurated(curatedTracks.first);
            },
            onSettings: widget.onOpenSettings,
          ),
          const SizedBox(height: 22),
          _PopularSection(onPlay: _playCurated),
          const SizedBox(height: 22),
          GridView.count(
            crossAxisCount: 4,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.35,
            children: [
              for (final c in HomeScreen._heroCategories)
                TrackGridCard(
                  title: c.title,
                  subtitle: c.subtitle,
                  icon: c.icon,
                  color: c.color,
                  onTap: () {
                    search.run(c.query);
                    widget.onOpenSearch();
                  },
                ),
            ],
          ),
          const SizedBox(height: 22),
          _RecentSection(
            player: player,
            onOpenLibrary: widget.onOpenLibrary,
            onPlayCurated: _playCurated,
          ),
        ],
      ),
    );
  }
}

class _PopularSection extends StatelessWidget {
  const _PopularSection({required this.onPlay});

  final Future<void> Function(CuratedTrack track) onPlay;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.whatshot_rounded,
                size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            const Text(
              'Популярно сейчас',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final track in HomeScreen._popular) ...[
              Expanded(
                child: _CuratedTile(
                  track: track,
                  onTap: () => onPlay(track),
                ),
              ),
              if (track != HomeScreen._popular.last) const SizedBox(width: 12),
            ],
          ],
        ),
      ],
    );
  }
}

class _CuratedTile extends StatefulWidget {
  const _CuratedTile({required this.track, required this.onTap});

  final CuratedTrack track;
  final VoidCallback onTap;

  @override
  State<_CuratedTile> createState() => _CuratedTileState();
}

class _CuratedTileState extends State<_CuratedTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );

  void _setHover(bool hover) {
    if (hover) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => _setHover(true),
      onExit: (_) => _setHover(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            return Transform.scale(
              scale: 1.0 + 0.03 * t,
              child: Container(
                height: 96,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.surfaceHighlight,
                      AppColors.tile,
                    ],
                  ),
                  border: Border.all(
                    color: AppColors.tileBorder,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25 * t),
                      blurRadius: 18 * t,
                      spreadRadius: 1 * t,
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.35),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.waves_rounded,
                          size: 22, color: Colors.white),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${widget.track.genre} • ${widget.track.artist}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.play_circle_fill_rounded,
                      size: 20,
                      color: AppColors.textSecondary.withValues(alpha: 0.85),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Square cover inside the hero banner — artwork of the current track,
/// or a styled wave fallback when nothing is playing.
class _HeroCover extends StatelessWidget {
  const _HeroCover({required this.player});

  final PlayerService? player;

  @override
  Widget build(BuildContext context) {
    final track = player?.currentTrack;
    if (track == null || track.displayArtwork.isEmpty) {
      return Container(
        width: 86,
        height: 86,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: AppColors.primary.withValues(alpha: 0.10),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.28)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primary.withValues(alpha: 0.12),
              AppColors.primaryDark.withValues(alpha: 0.06),
            ],
          ),
        ),
        alignment: Alignment.center,
        child: Icon(Icons.waves_rounded, size: 34, color: AppColors.primary),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Cover(url: track.displayArtwork, size: 86, radius: 14),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.onPlay,
    required this.onSettings,
    this.player,
  });

  final VoidCallback onPlay;
  final VoidCallback onSettings;
  final PlayerService? player;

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
          _HeroCover(player: player),
          const SizedBox(width: 18),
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
    required this.onPlayCurated,
  });

  final PlayerService player;
  final VoidCallback onOpenLibrary;
  final Future<void> Function(CuratedTrack track) onPlayCurated;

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
          // Curated fallback — never leaves the screen empty.
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Попробуйте популярное — звук запустится сразу',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
              ...curatedTracks.take(4).map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _SmallCuratedRow(
                    track: t,
                    onTap: () => onPlayCurated(t),
                  ),
                ),
              ),
            ],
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

class _SmallCuratedRow extends StatelessWidget {
  const _SmallCuratedRow({required this.track, required this.onTap});

  final CuratedTrack track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.tile,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.tileBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(Icons.play_arrow, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${track.title} — ${track.artist}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              track.genre,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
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
