import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/screens/search_screen.dart';
import 'package:delta_sound/services/catalog_search_service.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/services/soundcloud_service.dart';
import 'package:delta_sound/services/youtube_service.dart';
import 'package:delta_sound/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // One shared SoundCloud client (so the working client ID is reused for
  // both search and stream resolution), one YouTube fallback service, one
  // catalog service wrapping both, and one player for the whole app.
  final soundCloud = SoundCloudService();
  final youtube = YouTubeService();
  final catalog = CatalogSearchService(soundCloud: soundCloud, youtube: youtube);
  final player = PlayerService(soundCloud: soundCloud, youtube: youtube)..init();

  runApp(
    MultiProvider(
      providers: [
        Provider<SoundCloudService>.value(value: soundCloud),
        Provider<YouTubeService>.value(value: youtube),
        Provider<CatalogSearchService>.value(value: catalog),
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
