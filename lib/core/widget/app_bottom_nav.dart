import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../routes/app_routes.dart';


class AppBottomNav extends StatelessWidget {
  final int currentIndex;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
  });

  void _onTap(int index) {
    switch (index) {
      case 0:
        if (Get.currentRoute != Routes.DIALER) {
          Get.offAllNamed(Routes.DIALER);
        }
        break;

      case 1:
        if (Get.currentRoute != Routes.CALL_HISTORY) {
          Get.offAllNamed(Routes.CALL_HISTORY);
        }
        break;

      case 2:
        if (Get.currentRoute != Routes.SETTINGS) {
          Get.offAllNamed(Routes.SETTINGS);
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      height: 62, // 👈 slim height
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(
          top: BorderSide(
            color: cs.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavItem(
            icon: Icons.dialpad,
            label: 'Dialer',
            index: 0,
            currentIndex: currentIndex,
            onTap: _onTap,
          ),
          _NavItem(
            icon: Icons.history,
            label: 'History',
            index: 1,
            currentIndex: currentIndex,
            onTap: _onTap,
            highlight: true,
          ),
          _NavItem(
            icon: Icons.settings,
            label: 'Settings',
            index: 2,
            currentIndex: currentIndex,
            onTap: _onTap,
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index;
  final int currentIndex;
  final bool highlight;
  final Function(int) onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.index,
    required this.currentIndex,
    required this.onTap,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isActive = index == currentIndex;

    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? cs.primary.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: highlight ? 26 : 24,
              color: isActive ? cs.primary : cs.onSurfaceVariant,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive ? cs.primary : cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
