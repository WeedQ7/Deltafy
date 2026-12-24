/// Browser-like headers shared by all HTTP requests.
///
/// Cloudflare and SoundCloud's API refuse bare requests (HTTP 403). Sending
/// full browser-ish headers is the standard practice for public-API clients
/// and is what the official web players do.
class HttpHeaders {
  HttpHeaders._();

  static const String userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';

  /// Header set for SoundCloud REST API calls.
  static const Map<String, String> soundCloud = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
    'Accept': 'application/json, text/javascript, */*; q=0.01',
    'Accept-Language': 'ru-RU,ru;q=0.9,en-US;q=0.8,en;q=0.7',
    'Referer': 'https://soundcloud.com/',
    'Origin': 'https://soundcloud.com',
  };

  /// Same family of headers, but pointing at YouTube (correct referer/origin).
  static const Map<String, String> youtube = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
    'Accept': 'application/json, text/javascript, */*; q=0.01',
    'Accept-Language': 'ru-RU,ru;q=0.9,en-US;q=0.8,en;q=0.7',
    'Referer': 'https://www.youtube.com/',
    'Origin': 'https://www.youtube.com',
  };
}
