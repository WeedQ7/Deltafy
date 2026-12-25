import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:delta_sound/models/track.dart';

/// A single parsed LRC line.
class LyricLine {
  const LyricLine({required this.offsetMs, required this.text});

  final int offsetMs;
  final String text;
}

/// Result of a lyrics lookup: the parsed lines, or a friendly message.
class LyricsResult {
  const LyricsResult.found(this.lines) : error = null;
  const LyricsResult.notFound(this.error) : lines = const [];

  final List<LyricLine> lines;
  final String? error;

  bool get found => error == null;
}

/// Fetches and parses synced lyrics from the public LRCLIB API.
///
/// Never throws — a network failure returns a friendly error string and
/// the panel hides itself gracefully.
class LyricsService {
  LyricsService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 5);

  Future<LyricsResult> fetch(Track track) async {
    try {
      final uri = Uri.https('lrclib.net', '/api/get', {
        'artist_name': track.artist,
        'track_name': track.title,
      });
      final response = await _client
          .get(uri, headers: const {'User-Agent': 'DeltaSound/1.0'})
          .timeout(_timeout);
      if (response.statusCode != 200) {
        return const LyricsResult.notFound('Текст не найден для этой песни');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return const LyricsResult.notFound('Пустой ответ LRCLIB');
      }
      final synced = decoded['syncedLyrics'] as String?;
      if (synced == null || synced.trim().isEmpty) {
        return const LyricsResult.notFound('У этой песни нет синхронного текста');
      }
      final lines = parseSyncedLrc(synced);
      if (lines.isEmpty) {
        return const LyricsResult.notFound('Синхронный текст не разобран');
      }
      return LyricsResult.found(lines);
    } catch (_) {
      return const LyricsResult.notFound('Не удалось загрузить текст песни');
    }
  }

  /// Parses LRC format lines — `[mm:ss.xx] текст`.
  ///
  /// Tolerates `[mm:ss]` (centi-seconds optional) and extra spaces.
  static List<LyricLine> parseSyncedLrc(String raw) {
    final result = <LyricLine>[];
    final pattern = RegExp(r'\[(\d+):(\d+(?:[.,]\d+)?)\]\s*(.*)');
    for (final rawLine in raw.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final match = pattern.firstMatch(line);
      if (match == null) continue;
      final minutes = int.parse(match.group(1)!);
      final secondsStr = match.group(2)!.replaceAll(',', '.');
      final sec = double.tryParse(secondsStr);
      if (sec == null) continue;
      final offset = (minutes * 60 * 1000) + (sec * 1000).round();
      final text = match.group(3)!.trim();
      if (text.isEmpty) continue;
      result.add(LyricLine(offsetMs: offset, text: text));
    }
    return result..sort((a, b) => a.offsetMs.compareTo(b.offsetMs));
  }
}
