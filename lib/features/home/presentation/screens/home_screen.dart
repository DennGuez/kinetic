import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/app_bottom_nav_bar.dart';
import '../../../../core/presentation/widgets/app_top_nav_bar.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../../workout/presentation/providers/workout_providers.dart';
import '../widgets/daily_workout_card.dart';
import '../widgets/progress_card.dart';
import '../widgets/start_workout_fab.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weeklyCardsAsync = ref.watch(weeklyWorkoutCardsProvider);

    return Scaffold(
      appBar: const AppTopNavBar(),
      extendBody: true,
      bottomNavigationBar: const AppBottomNavBar(currentIndex: 0),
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
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const _HomeHeader(),
                      const SizedBox(height: 32),
                      const ProgressCard(),
                      const SizedBox(height: 32),
                      weeklyCardsAsync.when(
                        data: _WeeklyCardsList.new,
                        loading: () => const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                        error: (error, stackTrace) => Center(
                          child: Text(
                            'Error loading sessions: $error',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 100,
            child: Align(
              alignment: Alignment.centerRight,
              child: const StartWorkoutFab(),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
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
          style: AppTypography.displayLg.copyWith(color: AppColors.surfaceTint),
        ),
      ],
    );
  }
}

class _WeeklyCardsList extends StatelessWidget {
  final List<WeeklyWorkoutCardViewModel> cards;

  const _WeeklyCardsList(this.cards);

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var index = 0; index < cards.length; index += 1) {
      final card = cards[index];
      children.add(
        DailyWorkoutCard(
          dayName: card.dayName,
          workoutName: card.workoutName,
          state: card.state,
        ),
      );

      if (index < cards.length - 1) {
        children.add(const SizedBox(height: 16));
      }
    }

    return Stack(
      children: [
        Positioned(
          left: 39,
          top: 24,
          bottom: 24,
          width: 2,
          child: Container(color: AppColors.surfaceContainerHigh),
        ),
        Column(children: children),
      ],
    );
  }
}
