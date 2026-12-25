import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

/// Extracts the dominant, saturated color from a remote artwork URL.
///
/// Used by the adaptive background. Pure Dart (package:image) so it runs
/// on Windows without native code. Failures (network, decode, empty)
/// resolve to null and the background stays OLED black.
class DominantColorService {
  DominantColorService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const int _sampleStep = 6;
  static const int _maxBytes = 3 * 1024 * 1024;

  Future<Color?> dominantColor(String url) async {
    try {
      if (url.isEmpty) return null;
      final response = await _client.get(Uri.parse(url)).timeout(
        const Duration(seconds: 5),
      );
      if (response.statusCode != 200) return null;
      final bytes = response.bodyBytes;
      if (bytes.isEmpty || bytes.length > _maxBytes) return null;
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;

      // Bucket pixels by quantized RGB and keep the most frequent one.
      final Map<int, int> buckets = {};
      for (var y = 0; y < decoded.height; y += _sampleStep) {
        for (var x = 0; x < decoded.width; x += _sampleStep) {
          final pixel = decoded.getPixel(x, y);
          final r = pixel.r.toInt().clamp(0, 255);
          final g = pixel.g.toInt().clamp(0, 255);
          final b = pixel.b.toInt().clamp(0, 255);
          // Skip near-black / near-white / grey pixels — background clutter.
          final maxC = [r, g, b].reduce((a, c) => a > c ? a : c);
          final minC = [r, g, b].reduce((a, c) => a < c ? a : c);
          if (maxC < 40 || maxC > 230 || maxC - minC < 20) continue;
          final key = ((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4);
          buckets[key] = (buckets[key] ?? 0) + 1;
        }
      }
      if (buckets.isEmpty) return null;

      final best =
          buckets.entries.reduce((a, b) => a.value > b.value ? a : b).key;
      // Mid-value of the selected bucket.
      final rr = ((best >> 8) & 0x0F) * 16 + 8;
      final gg = ((best >> 4) & 0x0F) * 16 + 8;
      final bb = (best & 0x0F) * 16 + 8;
      return Color.fromRGBO(rr.clamp(0, 255), gg.clamp(0, 255), bb.clamp(0, 255), 1.0);
    } catch (_) {
      return null;
    }
  }
}
