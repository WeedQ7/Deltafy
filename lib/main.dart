import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/services/search_session.dart';
import 'package:delta_sound/services/safe_http_overrides.dart'
    if (dart.library.io) 'package:delta_sound/services/safe_http_overrides_io.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/services/soundcloud_service.dart';
import 'package:delta_sound/theme/app_theme.dart';
import 'package:delta_sound/widgets/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Optional, honest TLS-inspection (corporate VPN) support — never trusts
  // everything globally. See SafeHttpOverrides.
  SafeHttpOverrides.install();

  // One shared SoundCloud client (so the working client ID is reused for
  // both search and stream resolution), one search session, and one player
  // for the whole app. Everything is synchronous and non-blocking at start.
  final soundCloud = SoundCloudService();
  final search = SearchSession(soundCloud: soundCloud);
  final player = PlayerService(soundCloud: soundCloud)..init();

  // Zone guard: no network/plugin error can crash the app — it is logged
  // and the UI just shows the friendly state (degraded content, empty
  // list skeleton) instead of dying.
  runZonedGuarded(() {
    runApp(
      MultiProvider(
        providers: [
          Provider<SoundCloudService>.value(value: soundCloud),
          Provider<SearchSession>.value(value: search),
          Provider<PlayerService>.value(value: player),
        ],
        child: const DeltaSoundApp(),
      ),
    );
  }, (error, stack) {
    debugPrint('Global error (app survived): $error');
  });
}

class DeltaSoundApp extends StatelessWidget {
  const DeltaSoundApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DeltaSound',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AppShell(),
    );
  }
}
