import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Page 2, 8, 13, 18 floating rounded pill bottom navigation bar with 3 tabs:
/// Katalog | Daftar bacaan | Profil
class FloatingBottomNav extends StatelessWidget {
  const FloatingBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    const items = <({IconData icon, IconData activeIcon, String label, String keyName})>[
      (
        icon: Icons.search_rounded,
        activeIcon: Icons.search_rounded,
        label: 'Katalog',
        keyName: 'nav_katalog',
      ),
      (
        icon: Icons.chrome_reader_mode_outlined,
        activeIcon: Icons.chrome_reader_mode_rounded,
        label: 'Daftar bacaan',
        keyName: 'nav_daftar_bacaan',
      ),
      (
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: 'Profil',
        keyName: 'nav_profil',
      ),
    ];

    return Container(
      color: p.canvas,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: p.hairline, width: 1),
              boxShadow: [
                BoxShadow(
                  color: AppColors.tinta
                      .withValues(alpha: p.isDark ? 0.35 : 0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: List.generate(items.length, (index) {
                final item = items[index];
                final selected = currentIndex == index;
                final color = selected ? p.nila : p.inkMuted;

                return Expanded(
                  child: InkWell(
                    key: Key(item.keyName),
                    onTap: () => onTap(index),
                    borderRadius: BorderRadius.circular(24),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            selected ? item.activeIcon : item.icon,
                            size: 22,
                            color: color,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
