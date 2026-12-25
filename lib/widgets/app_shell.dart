import 'package:flutter/material.dart';
import 'package:delta_sound/screens/home_screen.dart';
import 'package:delta_sound/screens/library_screen.dart';
import 'package:delta_sound/screens/search_screen.dart';
import 'package:delta_sound/screens/settings_screen.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/widgets/bottom_player_bar.dart';
import 'package:delta_sound/widgets/queue_sidebar.dart';
import 'package:delta_sound/widgets/sidebar.dart';

/// Three-column desktop shell:
/// 72px sidebar | main content | 280px queue sidebar + 88px bottom bar.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selected = 0;

  late final List<Widget> _screens = [
    HomeScreen(
      onOpenSearch: () => _goTo(1),
      onOpenLibrary: () => _goTo(2),
      onOpenSettings: () => _goTo(3),
    ),
    const SearchScreen(),
    LibraryScreen(onOpenSearch: () => _goTo(1)),
    const SettingsScreen(),
  ];

  void _goTo(int index) => setState(() => _selected = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0E0E10),
              Color(0xFF121218),
              Color(0xFF0E0E10),
            ],
            stops: [0.0, 0.6, 1.0],
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Sidebar(selected: _selected, onTap: _goTo),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 4, 16),
                      child: IndexedStack(
                        index: _selected,
                        children: _screens,
                      ),
                    ),
                  ),
                  const QueueSidebar(),
                ],
              ),
            ),
            const BottomPlayerBar(),
          ],
        ),
      ),
    );
  }
}
