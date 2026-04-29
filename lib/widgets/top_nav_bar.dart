import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class TopNavBar extends StatelessWidget implements PreferredSizeWidget {
  const TopNavBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.topBarBackground,
        border: Border(
          bottom: BorderSide(
            color: Colors.white10,
            width: 1.0,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 64.0, // h-16
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.fitness_center,
                    color: AppColors.primaryFixed,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Elite Performance',
                    style: AppTypography.bodyLg.copyWith(
                      fontFamily: 'Lexend',
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      letterSpacing: -0.02 * 18,
                      color: AppColors.primaryFixed,
                    ),
                  ),
                ],
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.notifications),
                color: Colors.grey[400],
                splashRadius: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(64.0);
}
