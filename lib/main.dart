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

  // Optional honest TLS support for VPN TLS-inspection (see SafeHttpOverrides).
  // No-op on web/mobile; on Windows it trusts only the CA file configured
  // via --dart-define=VPN_CA_FILE=<path>, never "trust everything".
  SafeHttpOverrides.install();

  // One shared SoundCloud client (so the working client ID is reused for
  // both search and stream resolution), one search session, and one player
  // for the whole app.
  final soundCloud = SoundCloudService();
  final search = SearchSession(soundCloud: soundCloud);
  final player = PlayerService(soundCloud: soundCloud)..init();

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
