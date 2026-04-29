import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class BottomNavBar extends StatelessWidget {
  const BottomNavBar({super.key});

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
              icon: Icons.dashboard,
              label: 'HOME',
              isActive: true,
            ),
            _buildNavItem(
              icon: Icons.insights,
              label: 'STATS',
              isActive: false,
            ),
            _buildNavItem(
              icon: Icons.event_note,
              label: 'ROUTINES',
              isActive: false,
            ),
            _buildNavItem(
              icon: Icons.settings,
              label: 'SETTINGS',
              isActive: false,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isActive,
  }) {
    final color = isActive
        ? AppColors.bottomBarActiveText
        : AppColors.bottomBarInactiveText;

    return Expanded(
      child: InkWell(
        onTap: () {},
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
