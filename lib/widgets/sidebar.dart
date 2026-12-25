import 'package:flutter/material.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// Left navigation sidebar — glassmorphism rail.
class Sidebar extends StatelessWidget {
  const Sidebar({super.key, required this.selected, required this.onTap});

  static const double width = 68;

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
        border: const Border(
          right: BorderSide(color: Color.fromRGBO(255, 255, 255, 0.06)),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 6),
          // Logo — stylized wave in a gradient circle.
          ClipOval(
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1DB954), Color(0xFF0E7A3F)],
                ),
              ),
              child: const Icon(Icons.waves, color: Colors.black, size: 22),
            ),
          ),
          const SizedBox(height: 30),
          // Nav icons.
          ...List.generate(_items.length, (i) {
            final item = _items[i];
            final isSelected = selected == i;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Tooltip(
                message: item.label,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onTap(i),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.tileStrong : Colors.transparent,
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
                      size: 21,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            );
          }),
          const Spacer(),
          // User avatar with profile badge.
          Stack(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFFF9A5A), Color(0xFFE84393)],
                  ),
                  shape: BoxShape.circle,
                  border: Border.fromBorderSide(
                    BorderSide(color: Color(0x40FFFFFF), width: 1.5),
                  ),
                ),
                child: const Icon(Icons.person, color: Colors.white, size: 20),
              ),
              Positioned(
                right: -1,
                bottom: -1,
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: const BoxDecoration(
                    color: Color(0xFF1DB954),
                    shape: BoxShape.circle,
                    border: Border.fromBorderSide(
                      BorderSide(color: Color(0xFF0C0C0E), width: 1.5),
                    ),
                  ),
                  padding: const EdgeInsets.all(2),
                  child: const Icon(Icons.verified_user,
                      size: 9, color: Colors.black),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
