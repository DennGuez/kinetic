import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/app_tab_screen_shell.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../../workout/presentation/providers/workout_providers.dart';
import '../../../workout/domain/value_objects/workout_stats.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(workoutStatsProvider);

    return AppTabScreenShell(
      currentIndex: 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 32),
          statsAsync.when(
            data: _buildBentoGrid,
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            error: (error, stackTrace) => Text(
              'Error loading stats: $error',
              style: AppTypography.bodySm.copyWith(color: AppColors.error),
            ),
          ),
          const SizedBox(height: 32),
          _buildConsistencyChart(),
          const SizedBox(height: 32),
          _buildStrengthProgress(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Progress',
              style: AppTypography.displayLg.copyWith(
                color: AppColors.onBackground,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Your dedication over the last 30 days.',
              style: AppTypography.bodySm.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBentoGrid(WorkoutStats stats) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildBentoCard(
                icon: Icons.calendar_month,
                title: 'Total Workouts',
                value: '${stats.totalWorkouts}',
                subtitle: 'logged',
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildBentoCard(
                icon: Icons.local_fire_department,
                title: 'Streak',
                value: '${stats.currentStreak}',
                subtitle: 'days',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildBentoCard(
          icon: Icons.fitness_center,
          title: 'This Week',
          value: '${stats.completedThisWeek}',
          subtitle: 'sessions',
          isLarge: true,
        ),
      ],
    );
  }

  Widget _buildBentoCard({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    bool isLarge = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: AppTypography.labelBold.copyWith(
                    color: AppColors.onSurfaceVariant,
                    letterSpacing: 1.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: AppTypography.statLg.copyWith(
                  color: isLarge ? AppColors.onBackground : AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                subtitle,
                style: AppTypography.bodySm.copyWith(
                  color: isLarge
                      ? AppColors.onSurfaceVariant
                      : AppColors.primary.withValues(alpha: 0.6),
                  fontWeight: isLarge ? FontWeight.normal : FontWeight.w600,
                ),
              ),
            ],
          ),
          if (isLarge) ...[
            const SizedBox(height: 12),
            Container(
              height: 4,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(2),
              ),
              child: Row(
                children: [
                  Expanded(child: Container(color: AppColors.surfaceVariant)),
                  Expanded(child: Container(color: AppColors.outlineVariant)),
                  Expanded(
                    child: Container(color: AppColors.onTertiaryContainer),
                  ),
                  Expanded(child: Container(color: AppColors.primary)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildConsistencyChart() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Weekly Consistency',
                    style: AppTypography.headlineMd.copyWith(
                      color: AppColors.onBackground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Intensity mapped across your week.',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: const Icon(
                  Icons.more_horiz,
                  color: AppColors.onBackground,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 150,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _buildChartBar('M', 0.4, false),
                _buildChartBar('T', 0.85, true),
                _buildChartBar('W', 0.2, false),
                _buildChartBar('T', 1.0, true),
                _buildChartBar('F', 0.6, false),
                _buildChartBar('S', 0.1, false),
                _buildChartBar('S', 0.5, true, isToday: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartBar(
    String label,
    double heightRatio,
    bool isHigh, {
    bool isToday = false,
  }) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: FractionallySizedBox(
              heightFactor: heightRatio,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: isToday
                      ? AppColors.primary.withValues(alpha: 0.5)
                      : (isHigh
                            ? AppColors.primary
                            : AppColors.surfaceContainerHighest),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  border: isToday
                      ? const Border(
                          top: BorderSide(color: AppColors.primary, width: 2),
                        )
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: AppTypography.labelBold.copyWith(
              color: (isHigh || isToday)
                  ? AppColors.primary
                  : AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStrengthProgress() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Strength Progress',
          style: AppTypography.headlineMd.copyWith(
            color: AppColors.onBackground,
          ),
        ),
        const SizedBox(height: 16),
        _buildStrengthCard(
          'Squat',
          '315',
          '+15 lbs',
          Icons.accessibility_new,
          true,
        ),
        const SizedBox(height: 12),
        _buildStrengthCard(
          'Bench',
          '225',
          '+5 lbs',
          Icons.airline_seat_flat,
          true,
        ),
        const SizedBox(height: 12),
        _buildStrengthCard(
          'Deadlift',
          '405',
          'Maintained',
          Icons.fitness_center,
          false,
        ),
      ],
    );
  }

  Widget _buildStrengthCard(
    String title,
    String weight,
    String change,
    IconData icon,
    bool isUp,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.bodyLg.copyWith(
                      color: AppColors.onBackground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isUp
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : AppColors.surfaceBright,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isUp ? Icons.trending_up : Icons.trending_flat,
                          size: 14,
                          color: isUp
                              ? AppColors.primary
                              : AppColors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          change,
                          style: AppTypography.bodySm.copyWith(
                            color: isUp
                                ? AppColors.primary
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                weight,
                style: AppTypography.headlineMd.copyWith(
                  color: AppColors.onBackground,
                ),
              ),
              Text(
                '1RM',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
