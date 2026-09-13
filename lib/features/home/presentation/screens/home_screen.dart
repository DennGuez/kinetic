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

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? _selectedRoutineDayId;

  @override
  Widget build(BuildContext context) {
    final weeklyCardsAsync = ref.watch(weeklyWorkoutCardsProvider);
    final activeWorkout = ref.watch(activeWorkoutProvider);
    final weeklyCards =
        weeklyCardsAsync.asData?.value ?? const <WeeklyWorkoutCardViewModel>[];
    final selectedCard = weeklyCards
        .cast<WeeklyWorkoutCardViewModel?>()
        .firstWhere(
          (card) => card?.routineDayId == _selectedRoutineDayId,
          orElse: () => null,
        );

    if (activeWorkout != null && _selectedRoutineDayId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _selectedRoutineDayId = null;
          });
        }
      });
    }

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
                        data: (cards) => _WeeklyCardsList(
                          cards: cards,
                          selectedRoutineDayId: _selectedRoutineDayId,
                          hasActiveWorkout: activeWorkout != null,
                          onSelectRoutineDay: (routineDayId) {
                            setState(() {
                              _selectedRoutineDayId = routineDayId;
                            });
                          },
                        ),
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
              child: StartWorkoutFab(
                selectedCard: selectedCard,
                onWorkoutStarted: () {
                  if (!mounted) {
                    return;
                  }
                  setState(() {
                    _selectedRoutineDayId = null;
                  });
                },
              ),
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
  final String? selectedRoutineDayId;
  final bool hasActiveWorkout;
  final ValueChanged<String> onSelectRoutineDay;

  const _WeeklyCardsList({
    required this.cards,
    required this.selectedRoutineDayId,
    required this.hasActiveWorkout,
    required this.onSelectRoutineDay,
  });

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
          isEmptyRoutineDay: card.isEmptyRoutineDay,
          isSelected:
              !hasActiveWorkout &&
              card.routineDayId != null &&
              card.routineDayId == selectedRoutineDayId,
          onTap: card.routineDayId == null || hasActiveWorkout
              ? null
              : () => onSelectRoutineDay(card.routineDayId!),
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
