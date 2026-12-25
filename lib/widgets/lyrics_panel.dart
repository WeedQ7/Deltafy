import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/lyrics_service.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// Slide-out synced lyrics panel (Karaoke-style).
///
/// Pulls the synced LRC for the current track from LRCLIB, auto-scrolls
/// to the active line and highlights it in white/accent. If LRCLIB has no
/// synced lyrics for this track the panel shows a friendly fallback line.
/// Never blocks the UI — fetch is best-effort via the lyrics service.
class LyricsPanel extends StatefulWidget {
  const LyricsPanel({super.key});

  @override
  State<LyricsPanel> createState() => _LyricsPanelState();
}

class _LyricsPanelState extends State<LyricsPanel> {
  final LyricsService _service = LyricsService();
  final ScrollController _scroll = ScrollController();
  LyricsResult? _result;
  String? _loadedForTrackId;
  bool _loading = false;
  int _currentLine = -1;

  void _fetch(Track track) {
    if (track.id == _loadedForTrackId) return;
    _loading = true;
    _loadedForTrackId = track.id;
    _result = null;
    _currentLine = -1;
    _service.fetch(track).then((result) {
      if (!mounted) return;
      setState(() {
        _result = result;
        _loading = false;
      });
    });
  }

  int? _findLine(int positionMs, List<({int offsetMs, String line})> lines) {
    for (var i = lines.length - 1; i >= 0; i--) {
      if (lines[i].offsetMs <= positionMs) return i;
    }
    return null;
  }

  void _scheduleScroll(int posMs, List<({int offsetMs, String line})> lines) {
    final idx = _findLine(posMs, lines);
    if (idx == _currentLine) return;
    _currentLine = idx ?? -1;
    if (_currentLine < 0) return;
    // Scroll outside the builder lifecycle (post-frame) and re-check
    // validity — the panel may unmount during the animation.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!_scroll.hasClients) return;
      final target = (_currentLine * 34.0 - 120)
          .clamp(0.0, _scroll.position.maxScrollExtent);
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final track = player.currentTrack;
    if (track != null) _fetch(track);

    return Material(
      color: const Color(0xFF0C0C0E),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _header(context, player, track),
              const Divider(height: 1, color: Color(0x14FFFFFF)),
              Expanded(
                child: track == null
                    ? _idle(context)
                    : _loading || _result == null
                        ? _loadingWidget()
                        : !_result!.found
                            ? _notFound(_result!.error ?? 'Текст не найден')
                            : _lyrics(player, _result!.lines),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, PlayerService player, Track? track) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Row(
        children: [
          Icon(Icons.lyrics, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              track?.title ?? 'Синхронизированные тексты',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }

  Widget _idle(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Выберите трек — тексты появятся здесь',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _loadingWidget() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppColors.primary),
          const SizedBox(height: 12),
          const Text('Поиск текста…',
              style: TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _notFound(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _lyrics(PlayerService player, List<({int offsetMs, String line})> lines) {
    return StreamBuilder<Duration>(
      stream: player.positionStream,
      initialData: Duration.zero,
      builder: (context, snap) {
        final posMs = (snap.data ?? Duration.zero).inMilliseconds;
        _scheduleScroll(posMs, lines);
        return ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.symmetric(vertical: 16),
          itemCount: lines.length,
          itemBuilder: (context, i) {
            final line = lines[i];
            final active = i == _currentLine;
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 26),
              child: Text(
                line.line,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                  color: active
                      ? Colors.white
                      : AppColors.textSecondary.withValues(alpha: 0.72),
                  height: 1.45,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
