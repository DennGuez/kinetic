import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../theme/app_colors.dart';

class AppBottomNavBar extends StatelessWidget {
  final int currentIndex;

  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: const BoxDecoration(
        color: AppColors.bottomBarBackground,
        border: Border(top: BorderSide(color: Colors.white10)),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(8),
          topRight: Radius.circular(8),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavItem(
              icon: Icons.dashboard,
              label: 'HOME',
              isActive: currentIndex == 0,
              route: '/home',
            ),
            _NavItem(
              icon: Icons.insights,
              label: 'STATS',
              isActive: currentIndex == 1,
              route: '/stats',
            ),
            _NavItem(
              icon: Icons.event_note,
              label: 'ROUTINES',
              isActive: currentIndex == 2,
              route: '/routines',
            ),
            _NavItem(
              icon: Icons.settings,
              label: 'SETTINGS',
              isActive: currentIndex == 3,
              route: '/settings',
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final String route;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? AppColors.bottomBarActiveText
        : AppColors.bottomBarInactiveText;

    return Expanded(
      child: InkWell(
        onTap: isActive ? null : () => context.go(route),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 10,
                fontWeight: FontWeight.w500,
                letterSpacing: 1,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
