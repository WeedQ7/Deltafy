import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/screens/search_screen.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/services/soundcloud_service.dart';
import 'package:delta_sound/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // One shared SoundCloud client (so the working client ID is reused for
  // both search and stream resolution) and one player for the whole app.
  final soundCloud = SoundCloudService();
  final player = PlayerService(soundCloud: soundCloud)..init();

  runApp(
    MultiProvider(
      providers: [
        Provider<SoundCloudService>.value(value: soundCloud),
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
      home: const SearchScreen(),
    );
  }
}
