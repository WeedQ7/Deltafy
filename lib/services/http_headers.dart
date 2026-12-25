/// Browser-like headers for every SoundCloud REST API request.
///
/// Cloudflare and SoundCloud's API refuse bare requests (HTTP 403). Sending
/// the same headers Chrome sends to soundcloud.com is the standard practice
/// for public-API clients — it is what the official web player does.
class HttpHeaders {
  HttpHeaders._();

  static const String userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';

  /// Header set for SoundCloud REST calls. Mirrors what the official
  /// soundcloud.com player sends (User-Agent + Referer + Origin).
  static const Map<String, String> soundCloud = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
    'Accept': 'application/json',
    'Accept-Language': 'ru-RU,ru;q=0.9,en-US;q=0.8,en;q=0.7',
    'Referer': 'https://soundcloud.com/',
    'Origin': 'https://soundcloud.com',
  };
}
