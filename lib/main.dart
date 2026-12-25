import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/services/app_settings_service.dart';
import 'package:delta_sound/services/dsp_service.dart';
import 'package:delta_sound/services/endless_flow_service.dart';
import 'package:delta_sound/services/multi_source_service.dart';
import 'package:delta_sound/services/search_session.dart';
import 'package:delta_sound/services/safe_http_overrides.dart'
    if (dart.library.io) 'package:delta_sound/services/safe_http_overrides_io.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/services/soundcloud_service.dart';
import 'package:delta_sound/services/theme_accent_service.dart';
import 'package:delta_sound/theme/app_theme.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/widgets/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // TLS-inspection (corporate VPN) support — see SafeHttpOverrides.
  SafeHttpOverrides.install();

  // One shared SoundCloud client (so the working client ID is reused for
  // both search and stream resolution), one search session, one player,
  // one DSP service, one auto-queue flow and one multi-source router —
  // all synchronous and non-blocking at start. No UI waits on the network.
  final settings = AppSettingsService();
  final accent = ThemeAccentService(settings);
  final soundCloud = SoundCloudService();
  final sources = MultiSourceService(soundCloud: soundCloud);
  final search = SearchSession(sources: sources);
  final player = PlayerService(soundCloud: soundCloud)..init();
  final dsp = DsPService(player);
  final endlessFlow = EndlessFlowService(soundCloud: soundCloud);

  // «Моя Волна»: auto-replenish the queue when the remaining tracks drop
  // below the threshold. Fired on every successful track start.
  player.onTrackStarted = (track) {
    endlessFlow.trackStarted(
      track,
      player.queue,
      player.currentIndex ?? 0,
      player.history,
      (t) => player.enqueue(t),
    );
  };

  // React to settings changes at runtime.
  // - Accent changes re-apply the palette only (listener below).
  // - Proxy changes force a client rebuild so the new proxy takes effect.
  var lastProxy = '';
  settings.addListener(() {
    accent.applyLoaded();
    final proxyHost = settings.hasCustomProxy ? settings.proxyHost : null;
    final proxyPort = settings.hasCustomProxy ? settings.proxyPort : null;
    final key = '$proxyHost:$proxyPort';
    if (key == lastProxy) return;
    lastProxy = key;
    SafeHttpOverrides.setProxy(proxyHost, proxyPort);
    soundCloud.recreateClient();
  });

  // Non-blocking: defaults apply now; persisted values land shortly after.
  unawaited(settings.load());

  // Zone guard: no network/plugin error can crash the app — it is logged
  // and the UI just shows the friendly state (degraded content, empty
  // list skeleton) instead of dying.
  runZonedGuarded(() {
    runApp(
      MultiProvider(
        providers: [
          Provider<AppSettingsService>.value(value: settings),
          Provider<ThemeAccentService>.value(value: accent),
          Provider<SoundCloudService>.value(value: soundCloud),
          Provider<MultiSourceService>.value(value: sources),
          Provider<SearchSession>.value(value: search),
          Provider<PlayerService>.value(value: player),
          Provider<DsPService>.value(value: dsp),
          Provider<EndlessFlowService>.value(value: endlessFlow),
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
    // Re-theme whenever the accent changes.
    final accent = context.watch<ThemeAccentService>();
    final colors = accent.accent.themeColor;
    AppColors.setPrimary(colors);

    return MaterialApp(
      title: 'DeltaSound',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AppShell(),
    );
  }
}
