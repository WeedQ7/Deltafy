/// Global, non-UI configuration for DeltaSound.
///
/// Everything here is intentionally simple and easy to tweak.
class AppConfig {
  const AppConfig._();

  /// Optional CORS proxy used ONLY for Flutter Web search.
  ///
  /// SoundCloud's public API does not send CORS headers, so a browser
  /// `fetch()` to `api.soundcloud.com` is blocked. On iOS/Android the
  /// request is native (no CORS) and this is ignored.
  ///
  /// For local web testing run `dart run tool/cors_proxy.dart` and set
  /// this to `http://localhost:8080`. Leave empty to hit the API directly.
  static const String webProxyUrl = '';

  /// Strict "music only" duration filter: 1 minute .. 10 minutes.
  /// Keeps podcasts / long-form "blog" content out of the results.
  static const int minDurationMs = 60 * 1000;
  static const int maxDurationMs = 10 * 60 * 1000;

  /// How many candidates to request per search (we filter down client-side).
  static const int searchLimit = 50;
}
