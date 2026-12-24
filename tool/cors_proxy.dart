/// Dev-only CORS proxy so Flutter **Web** can call the SoundCloud API.
///
/// SoundCloud's API does not send CORS headers, so a browser `fetch()` is
/// blocked. This tiny server forwards a target URL (passed as `?url=`) and
/// adds `Access-Control-Allow-Origin: *` to the response.
///
/// Usage:
///   1. Run:   dart run tool/cors_proxy.dart
///   2. Set:   AppConfig.webProxyUrl = 'http://localhost:8080'
///             (in lib/config/app_config.dart)
///   3. Run:   flutter run -d chrome
///
/// Native (iOS/Android) does NOT need this — keep webProxyUrl empty there.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:shelf/shelf.dart' as shelf;
import 'package:shelf/shelf_io.dart' as io;

Future<void> main(List<String> args) async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '8080') ?? 8080;

  final handler = const shelf.Pipeline()
      .addMiddleware(_corsMiddleware)
      .addHandler(_proxy);

  final server = await io.serve(handler, InternetAddress.loopbackIPv4, port);
  print('DeltaSound dev CORS proxy  ->  http://localhost:$port');
  print('Set AppConfig.webProxyUrl = "http://localhost:$port"');

  // Keep the process alive until Ctrl-C.
  await ProcessSignal.sigint.watch().first;
  await server.close(force: true);
}

shelf.Middleware get _corsMiddleware => shelf.createMiddleware(
      requestHandler: (request) {
        if (request.method == 'OPTIONS') {
          return _cors(shelf.Response.ok(''));
        }
        return null;
      },
      responseHandler: (response) => _cors(response),
    );

shelf.Response _cors(shelf.Response response) => response.change(headers: {
      'access-control-allow-origin': '*',
      'access-control-allow-methods': 'GET, OPTIONS',
      'access-control-allow-headers': '*',
    });

Future<shelf.Response> _proxy(shelf.Request request) async {
  final target = request.requestedUri.queryParameters['url'];
  if (target == null || target.isEmpty) {
    return shelf.Response.badRequest(body: 'Missing "url" query parameter.');
  }

  final targetUri = Uri.tryParse(target);
  if (targetUri == null || !targetUri.hasScheme) {
    return shelf.Response.badRequest(body: 'Invalid target URL: $target');
  }

  final client = HttpClient();
  try {
    final req = await client.getUrl(targetUri);
    req.headers.set('User-Agent', 'DeltaSound/1.0');
    req.headers.set('Accept', '*/*');
    final resp = await req.close();
    final bytes = await resp.expand((c) => c).toList();

    return shelf.Response(
      resp.statusCode,
      body: Stream.value(Uint8List.fromList(bytes)),
      headers: {
        'content-type':
            resp.headers.contentType?.toString() ?? 'application/octet-stream',
      },
    );
  } on HttpException catch (e) {
    return shelf.Response(502, body: 'Upstream error: $e');
  } finally {
    client.close();
  }
}
