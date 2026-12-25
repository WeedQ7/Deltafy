import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/services/search_session.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/widgets/search_bar.dart';
import 'package:delta_sound/widgets/track_list_item.dart';

/// Search tab — the SoundCloud results view.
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DeltaSearchBar(
          autofocus: widget.autofocus,
          onSubmitted: (q) => search.run(q),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _Body(search: search),
        ),
      ],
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
