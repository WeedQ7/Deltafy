import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/services/soundcloud_service.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/widgets/mini_player.dart';
import 'package:delta_sound/widgets/search_bar.dart';
import 'package:delta_sound/widgets/track_list_item.dart';

/// Home screen: compact search + minimalist results list + bottom mini-player.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  List<Track> _tracks = [];
  bool _loading = false;
  String? _error;
  bool _searched = false;
  PlayerService? _player;
  String? _lastShownPlayerError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = context.read<PlayerService>();
    if (_player != p) {
      _player?.removeListener(_showPlayerError);
      _player = p;
      _player!.addListener(_showPlayerError);
    }
  }

  @override
  void dispose() {
    _player?.removeListener(_showPlayerError);
    super.dispose();
  }

  /// Surfaces playback errors (e.g. stream 403) as a SnackBar instead of
  /// failing silently.
  void _showPlayerError() {
    final p = _player;
    if (p == null) return;
    final err = p.error;
    if (err == null || err == _lastShownPlayerError) return;
    _lastShownPlayerError = err;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err), duration: const Duration(seconds: 4)),
    );
    p.clearError();
  }

  Future<void> _doSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;

    final service = context.read<SoundCloudService>();
    setState(() {
      _loading = true;
      _error = null;
      _searched = true;
      _tracks = [];
    });

    try {
      final results = await service.search(q);
      if (!mounted) return;
      setState(() => _tracks = results);
    } on SoundCloudException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DeltaSound',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DeltaSearchBar(onSubmitted: _doSearch),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
            if (player.currentTrack != null) const MiniPlayer(),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (!_searched) {
      return const Center(
        child: Text(
          'Search for music (1–10 min tracks only)',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _error!,
            style: const TextStyle(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (_tracks.isEmpty) {
      return const Center(
        child: Text(
          'No music found.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView.separated(
      itemCount: _tracks.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, color: Colors.white10, indent: 72),
      itemBuilder: (_, i) => TrackListItem(track: _tracks[i]),
    );
  }
}
