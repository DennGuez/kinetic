import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import 'app_bottom_nav_bar.dart';
import 'app_top_nav_bar.dart';

class AppTabScreenShell extends StatelessWidget {
  final int currentIndex;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AppTabScreenShell({
    super.key,
    required this.currentIndex,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 120),
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopNavBar(),
      extendBody: true,
      bottomNavigationBar: AppBottomNavBar(currentIndex: currentIndex),
      body: Stack(
        children: [
          Positioned(
            top: -50,
            left: -50,
            right: -50,
            height: 400,
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -1),
                  radius: 0.8,
                  colors: [
                    AppColors.primaryFixed.withValues(alpha: 0.05),
                    AppColors.background,
                    AppColors.background,
                  ],
                  stops: const [0, 0.5, 1],
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(padding: padding, child: child),
          ),
        ],
      ),
    );
  }
}
