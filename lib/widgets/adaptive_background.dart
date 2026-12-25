import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/services/dominant_color_service.dart';

/// Fluid adaptive background (Dotify + Apple Music style).
///
/// When a track is playing, samples the dominant color of its artwork and
/// renders soft blurred light blobs over the OLED-black canvas. The fetch
/// is fire-and-forget, time-boxed (5s) and re-run only when the artwork
/// actually changes; failures render the plain black canvas — the UI never
/// waits on it.
///
/// IMPORTANT: every decorative layer sits behind [IgnorePointer], so the
/// background can never intercept taps, scroll or slider drags. Main
/// content is always the top layer and fully interactive.
class AdaptiveBackground extends StatefulWidget {
  const AdaptiveBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AdaptiveBackground> createState() => _AdaptiveBackgroundState();
}

class _AdaptiveBackgroundState extends State<AdaptiveBackground> {
  final DominantColorService _extractor = DominantColorService();
  Timer? _debounce;
  String? _lastArtworkUrl;
  Color? _accent;

  void _onArtworkChanged(String? artworkUrl) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      if (artworkUrl == _lastArtworkUrl) return;
      _lastArtworkUrl = artworkUrl;
      if (artworkUrl == null || artworkUrl.isEmpty) {
        if (mounted) setState(() => _accent = null);
        return;
      }
      final color = await _extractor.dominantColor(artworkUrl);
      if (!mounted) return;
      setState(() => _accent = color);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    _onArtworkChanged(player.currentTrack?.displayArtwork);

    return Stack(
      children: [
        // OLED black canvas + deep gradient (static — drawn once).
        const Positioned.fill(
          child: IgnorePointer(
            ignoring: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF0C0C0E),
                    Color(0xFF121218),
                    Color(0xFF0C0C0E),
                  ],
                  stops: [0.0, 0.6, 1.0],
                ),
              ),
            ),
          ),
        ),
        // Blurred accent blobs — only animated when an accent is known.
        if (_accent != null)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: true,
              child: _BlobLayer(color: _accent!),
            ),
          ),
        // Main content — always on top, fully interactive.
        Positioned.fill(child: widget.child),
      ],
    );
  }
}

/// Two breathing light blobs (animated internally, cheap repaints only).
/// Wrapped in [IgnorePointer] by the parent — no hit testing.
class _BlobLayer extends StatefulWidget {
  const _BlobLayer({required this.color});

  final Color color;

  @override
  State<_BlobLayer> createState() => _BlobLayerState();
}

class _BlobLayerState extends State<_BlobLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value * 2 * math.pi;
        return Stack(
          children: [
            _blob(
              size: 480,
              opacity: 0.20,
              offset: Offset(math.cos(t) * 140 - 260, math.sin(t * 0.8) * 110 - 200),
            ),
            _blob(
              size: 420,
              opacity: 0.15,
              offset: Offset(math.cos(t + math.pi) * 160 + 320,
                  math.sin(t * 0.7 + math.pi) * 120 - 90),
            ),
          ],
        );
      },
    );
  }

  Widget _blob({
    required double size,
    required double opacity,
    required Offset offset,
  }) {
    return Positioned(
      left: 0,
      top: 0,
      child: Transform.translate(
        offset: offset,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
          child: Opacity(
            opacity: opacity,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [widget.color, widget.color.withValues(alpha: 0.0)],
                  stops: const [0.0, 0.75],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
