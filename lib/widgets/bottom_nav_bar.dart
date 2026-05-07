import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_colors.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;

  const BottomNavBar({
    super.key,
    this.currentIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: const BoxDecoration(
        color: AppColors.bottomBarBackground,
        border: Border(
          top: BorderSide(
            color: Colors.white10,
            width: 1.0,
          ),
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(8.0),
          topRight: Radius.circular(8.0),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(
              context: context,
              icon: Icons.dashboard,
              label: 'HOME',
              isActive: currentIndex == 0,
              route: '/home',
            ),
            _buildNavItem(
              context: context,
              icon: Icons.insights,
              label: 'STATS',
              isActive: currentIndex == 1,
              route: '/stats',
            ),
            _buildNavItem(
              context: context,
              icon: Icons.event_note,
              label: 'ROUTINES',
              isActive: currentIndex == 2,
              route: '/routines',
            ),
            _buildNavItem(
              context: context,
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

  Widget _buildNavItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required bool isActive,
    required String route,
  }) {
    final color = isActive
        ? AppColors.bottomBarActiveText
        : AppColors.bottomBarInactiveText;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (!isActive) {
            context.go(route);
          }
        },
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
                letterSpacing: 0.1 * 10,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
