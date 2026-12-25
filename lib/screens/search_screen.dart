import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/data/curated_tracks.dart';
import 'package:delta_sound/services/multi_source_service.dart';
import 'package:delta_sound/services/search_session.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/widgets/search_bar.dart';
import 'package:delta_sound/widgets/track_list_item.dart';

/// Search tab — SoundCloud results with a source selector.
///
/// The [SearchSession] is shared so Home/Library cards can kick off a
/// search and land the user right back here.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.autofocus = true});

  final bool autofocus;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  bool _reserve = false;
  bool _playing = false;

  Future<void> _playCurated(CuratedTrack curated) async {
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
    final search = context.watch<SearchSession>();
    final sources = context.watch<MultiSourceService>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DeltaSearchBar(
          autofocus: widget.autofocus,
          onSubmitted: (q) => search.run(q),
        ),
        const SizedBox(height: 10),
        _SourceSelector(
          sources: sources,
          reserve: _reserve,
          onSource: (SourceFilter filter) {
            setState(() => _reserve = false);
            sources.setFilter(filter);
          },
          onReserve: () => setState(() => _reserve = true),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _reserve
              ? _ReserveView(onPlay: _playCurated)
              : _Body(search: search),
        ),
      ],
    );
  }
}

/// Source chips — [Все] [SoundCloud] [Резерв].
///
/// YouTube/VK are not offered (no honest public API — see the app docs).
class _SourceSelector extends StatelessWidget {
  const _SourceSelector({
    required this.sources,
    required this.reserve,
    required this.onSource,
    required this.onReserve,
  });

  final MultiSourceService sources;
  final bool reserve;
  final ValueChanged<SourceFilter> onSource;
  final VoidCallback onReserve;

  void _pick(SourceFilter filter) {
    onSource(filter);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Chip(
          label: 'Все',
          selected: !reserve && sources.filter == SourceFilter.all,
          onTap: () => _pick(SourceFilter.all),
        ),
        const SizedBox(width: 8),
        _Chip(
          label: 'SoundCloud',
          selected: !reserve && sources.filter == SourceFilter.soundCloud,
          onTap: () => _pick(SourceFilter.soundCloud),
        ),
        const SizedBox(width: 8),
        _Chip(
          label: 'Резерв',
          selected: reserve,
          onTap: onReserve,
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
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
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.16)
              : AppColors.tile,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.55)
                : AppColors.tileBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Curated starter picks — shown for the [Резерв] chip. Each row resolves
/// the real audio lazily through the SoundCloud chain on tap.
class _ReserveView extends StatelessWidget {
  const _ReserveView({required this.onPlay});

  final Future<void> Function(CuratedTrack track) onPlay;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: curatedTracks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final track = curatedTracks[i];
        return _ReserveTile(
          track: track,
          onTap: () => onPlay(track),
        );
      },
    );
  }
}

class _ReserveTile extends StatelessWidget {
  const _ReserveTile({required this.track, required this.onTap});

  final CuratedTrack track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.tile,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.tileBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.play_arrow, size: 20, color: AppColors.textPrimary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${track.genre} • ${track.artist}',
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
            Icon(
              Icons.play_circle_fill_rounded,
              size: 22,
              color: AppColors.primary.withValues(alpha: 0.85),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.search});

  final SearchSession search;

  @override
  Widget build(BuildContext context) {
    if (search.loading) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (search.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            search.error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
        ),
      );
    }
    if (search.lastQuery.isEmpty) {
      return const Center(
        child: Text(
          'Найдите музыку.\nТолько треки из SoundCloud, 1–10 минут.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
      );
    }
    if (search.tracks.isEmpty) {
      return Center(
        child: Text(
          'Ничего не найдено. Попробуйте другой запрос.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
      );
    }
    return ListView.separated(
      itemCount: search.tracks.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, color: Colors.white12, indent: 72),
      itemBuilder: (_, i) => TrackListItem(track: search.tracks[i]),
    );
  }
}
