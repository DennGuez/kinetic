import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/daily_card.dart';
import '../widgets/progress_card.dart';
import '../widgets/start_workout_fab.dart';
import '../widgets/top_nav_bar.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopNavBar(),
      extendBody: true,
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
      body: Stack(
        children: [
          // Ambient Background Glow
          Positioned(
            top: -50,
            left: -50,
            right: -50,
            height: 400,
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -1.0), // top
                  radius: 0.8,
                  colors: [
                    AppColors.primaryFixed.withValues(alpha: 0.05),
                    AppColors.background,
                    AppColors.background,
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),
          ),
          
          // Main Scrollable Content
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _buildHeader(),
                      const SizedBox(height: 32),
                      const ProgressCard(),
                      const SizedBox(height: 32),
                      _buildDailyCards(),
                    ]),
                  ),
                ),
              ],
            ),
          ),

          // Start Workout FAB positioned at bottom (above nav bar)
          const Positioned(
            bottom: 20, // To sit above the BottomNavBar and SafeArea
            left: 0,
            right: 0,
            child: StartWorkoutFab(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Weekly',
          style: AppTypography.displayLg.copyWith(
            color: AppColors.onBackground,
          ),
        ),
        Text(
          'Overview',
          style: AppTypography.displayLg.copyWith(
            color: AppColors.surfaceTint,
          ),
        ),
      ],
    );
  }

  Widget _buildDailyCards() {
    return Stack(
      children: [
        // Connection Line
        Positioned(
          left: 39, // approx 20 padding + 20 half of circle width - 1 half of line width
          top: 24,
          bottom: 24,
          width: 2,
          child: Container(
            color: AppColors.surfaceContainerHigh,
          ),
        ),
        
        // Cards List
        Column(
          children: const [
            DailyCard(
              dayName: 'Monday',
              workoutName: 'Push Day',
              state: DailyCardState.completed,
            ),
            SizedBox(height: 16),
            DailyCard(
              dayName: 'Tuesday',
              workoutName: 'Pull Day',
              state: DailyCardState.completed,
            ),
            SizedBox(height: 16),
            DailyCard(
              dayName: 'Wednesday',
              workoutName: 'Active Rest',
              state: DailyCardState.completed,
            ),
            SizedBox(height: 16),
            DailyCard(
              dayName: 'Thursday',
              workoutName: 'Leg Day',
              state: DailyCardState.current,
            ),
            SizedBox(height: 16),
            DailyCard(
              dayName: 'Friday',
              workoutName: 'Full Body',
              state: DailyCardState.pending,
            ),
            SizedBox(height: 16),
            DailyCard(
              dayName: 'Saturday',
              workoutName: 'Rest',
              state: DailyCardState.pending,
            ),
          ],
        ),
      ],
    );
  }
}
