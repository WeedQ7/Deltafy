import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/services/multi_source_service.dart';
import 'package:delta_sound/services/search_session.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/widgets/search_bar.dart';
import 'package:delta_sound/widgets/track_list_item.dart';

/// Search tab — SoundCloud results with a source selector.
///
/// Search state is shared via [SearchSession] so Home/Library cards can
/// kick off a search and land the user right back here.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.autofocus = true});

  final bool autofocus;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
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
        _SourceSelector(sources: sources),
        const SizedBox(height: 10),
        Expanded(
          child: _Body(search: search),
        ),
      ],
    );
  }
}

/// Source chips — SoundCloud is live; YouTube/VK are honestly unavailable.
class _SourceSelector extends StatelessWidget {
  const _SourceSelector({required this.sources});

  final MultiSourceService sources;

  static const _chips = <({SourceFilter filter, String label, bool available})>[
    (filter: SourceFilter.all, label: 'Все', available: true),
    (filter: SourceFilter.soundCloud, label: 'SoundCloud', available: true),
    (filter: SourceFilter.youtube, label: 'YouTube', available: false),
    (filter: SourceFilter.vk, label: 'VK', available: false),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final chip in _chips) ...[
          _Chip(
            label: chip.label,
            selected: sources.filter == chip.filter,
            enabled: chip.available,
            onTap: chip.available
                ? () => sources.setFilter(chip.filter)
                : null,
            note: chip.available
                ? null
                : 'Недоступен в этой сборке',
          ),
          const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.note,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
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
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? Colors.white
                    : (enabled ? AppColors.textSecondary : AppColors.textMuted),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (!enabled) ...[
              const SizedBox(width: 6),
              const Icon(Icons.lock_outline, size: 12, color: AppColors.textMuted),
            ],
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
      return const Center(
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
