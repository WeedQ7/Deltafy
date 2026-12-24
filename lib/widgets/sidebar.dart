import 'package:flutter/material.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// Left navigation sidebar — glassmorphism rail.
class Sidebar extends StatelessWidget {
  const Sidebar({super.key, required this.selected, required this.onTap});

  static const double width = 72;

  final int selected;
  final ValueChanged<int> onTap;

  static const _items = <({IconData icon, String label})>[
    (icon: Icons.home_rounded, label: 'Главная'),
    (icon: Icons.search, label: 'Поиск'),
    (icon: Icons.library_music_rounded, label: 'Медиатека'),
    (icon: Icons.settings_rounded, label: 'Настройки'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: const Border(right: BorderSide(color: Color.fromRGBO(255, 255, 255, 0.06))),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          // Logo.
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1DB954), Color(0xFF0E7A3F)],
                ),
              ),
              child: const Icon(Icons.graphic_eq, color: Colors.black, size: 24),
            ),
          ),
          const SizedBox(height: 32),
          // Nav icons.
          ...List.generate(_items.length, (i) {
            final item = _items[i];
            final isSelected = selected == i;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: Tooltip(
                  message: item.label,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => onTap(i),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.tile
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? const Color.fromRGBO(255, 255, 255, 0.14)
                              : Colors.transparent,
                          width: 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        item.icon,
                        size: 22,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
          const Spacer(),
          // User avatar.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF9A5A), Color(0xFFE84393)],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white24, width: 1.5),
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 20),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
