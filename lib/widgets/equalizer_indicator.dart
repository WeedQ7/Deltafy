import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// Animated 3-bar equalizer indicator shown next to the playing track.
class EqualizerIndicator extends StatefulWidget {
  const EqualizerIndicator({super.key, this.size = 18});

  final double size;

  @override
  State<EqualizerIndicator> createState() => _EqualizerIndicatorState();
}

class _EqualizerIndicatorState extends State<EqualizerIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
        ..repeat();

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
        const phases = [0.0, 2.1, 4.2];
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final phase in phases)
                FractionallySizedBox(
                  widthFactor: 0.26,
                  heightFactor:
                      0.25 + 0.75 * (0.5 + 0.5 * math.sin(t + phase)),
                  child: Container(
                    width: 3,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
