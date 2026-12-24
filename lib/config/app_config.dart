/// Global, non-UI configuration for DeltaSound.
///
/// Everything here is intentionally simple and easy to tweak.
class AppConfig {
  const AppConfig._();

  /// Optional CORS proxy used ONLY for Flutter Web *search* (never for
  /// audio playback — the stream CDN redirect works in a media element).
  ///
  /// SoundCloud's public API does not send CORS headers, so a browser
  /// `fetch()` to `api.soundcloud.com` is blocked. On iOS/Android the
  /// request is native (no CORS) and this is ignored.
  ///
  /// Set it at build/run time — no code edits needed:
  ///
  /// ```bash
  /// # local dev proxy (tool/cors_proxy.dart)
  /// flutter run -d chrome --dart-define=WEB_PROXY_URL=http://localhost:8080
  /// # or any `?url=` proxy, e.g. https://corsproxy.io:
  /// flutter build web --dart-define=WEB_PROXY_URL=https://corsproxy.io
  /// ```
  /// The Pages CI build passes the same value via the `WEB_PROXY_URL`
  /// repository variable.
  ///
  /// A template with a `{url}` placeholder is also supported, e.g.
  /// `https://api.allorigins.win/raw?url={url}`.
  static const String webProxyUrl =
      String.fromEnvironment('WEB_PROXY_URL');

  /// Routes [uri] through [webProxyUrl] when one is configured.
  /// Returns [uri] unchanged otherwise (native platforms / direct calls).
  static Uri proxied(Uri uri) {
    if (webProxyUrl.isEmpty) return uri;
    if (webProxyUrl.contains('{url}')) {
      return Uri.parse(
        webProxyUrl.replaceAll('{url}', Uri.encodeComponent(uri.toString())),
      );
    }
    final base =
        webProxyUrl.endsWith('/') ? webProxyUrl : '$webProxyUrl/';
    return Uri.parse(base).replace(queryParameters: {'url': uri.toString()});
  }

  /// Strict "music only" duration filter: 1 minute .. 10 minutes.
  /// Keeps podcasts / long-form "blog" content out of the results.
  static const int minDurationMs = 60 * 1000;
  static const int maxDurationMs = 10 * 60 * 1000;

  /// How many candidates to request per search (we filter down client-side).
  static const int searchLimit = 50;

  /// Optional YouTube "stream extractor" endpoint (e.g. a yt-dlp/Piped-style
  /// service exposing POST {url} → {"streamUrl": "…"}).
  ///
  /// YouTube's API serves video metadata only; just_audio can't play a
  /// YouTube watch URL. For the YouTube fallback to produce real audio you
  /// need a backend that returns a direct stream URL via this contract.
  /// Leave empty (default) to show YouTube results without playback —
  /// tracks will still render with a YouTube badge but cannot be played.
  static const String youtubeExtractorUrl =
      String.fromEnvironment('YOUTUBE_EXTRACTOR_URL');
}
