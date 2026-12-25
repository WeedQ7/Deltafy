import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/services/endless_flow_service.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// «Моя Волна» — glowing wave icon button.
///
/// Toggles [EndlessFlowService]: when enabled, the queue is auto-replenished
/// so the music never stops. Emits a soft pulsing glow when active.
class WaveButton extends StatefulWidget {
  const WaveButton({super.key, this.size = 40});

  final double size;

  @override
  State<WaveButton> createState() => _WaveButtonState();
}

class _WaveButtonState extends State<WaveButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flow = context.watch<EndlessFlowService>();
    final active = flow.enabled;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final glow = active ? 0.55 + 0.45 * math.sin(t * math.pi) : 0.0;
        return Semantics(
          button: true,
          label: 'Моя Волна',
          selected: active,
          child: GestureDetector(
            onTap: () => flow.toggle(),
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active
                    ? AppColors.primary.withValues(alpha: 0.18)
                    : const Color(0xFF1E1E24),
                border: Border.all(
                  color: active
                      ? AppColors.primary.withValues(alpha: 0.7)
                      : AppColors.tileBorder,
                  width: 1.2,
                ),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.45 * glow),
                          blurRadius: 18 + 14 * glow,
                          spreadRadius: 1 + 3 * glow,
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                Icons.waves_rounded,
                size: 19,
                color: active ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ),
        );
      },
    );
  }
}
