import 'package:flutter/material.dart';

/// A clamped, drag-friendly progress slider.
class SeekBar extends StatelessWidget {
  const SeekBar({
    super.key,
    required this.duration,
    required this.position,
    this.onChanged,
    this.onChangeEnd,
  });

  final Duration duration;
  final Duration position;
  final ValueChanged<Duration>? onChanged;
  final ValueChanged<Duration>? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final maxMs = duration.inMilliseconds.toDouble();
    final posMs = position.inMilliseconds.toDouble();
    final safeMax = maxMs <= 0 ? 1.0 : maxMs;
    final safePos = posMs.clamp(0.0, safeMax);

    return Slider(
      min: 0,
      max: safeMax,
      value: safePos,
      onChanged: (v) => onChanged?.call(Duration(milliseconds: v.round())),
      onChangeEnd: (v) => onChangeEnd?.call(Duration(milliseconds: v.round())),
    );
  }
}
