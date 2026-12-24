/// Formats a [Duration] as `m:ss` (or `h:mm:ss` for very long tracks).
String formatDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  final mm = h > 0 ? m.toString().padLeft(2, '0') : m.toString();
  final base = h > 0 ? '$h:${(m).toString().padLeft(2, '0')}' : mm;
  return '$base:${s.toString().padLeft(2, '0')}';
}
