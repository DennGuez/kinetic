import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../providers/workout_providers.dart';

class WorkoutDetailScreen extends ConsumerWidget {
  const WorkoutDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeWorkout = ref.watch(activeWorkoutProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: activeWorkout == null
            ? _EmptyWorkoutDetail(onBack: () => context.pop())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => context.pop(),
                          icon: const Icon(
                            Icons.arrow_back,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Workout Detail',
                            style: AppTypography.headlineMd.copyWith(
                              color: AppColors.onBackground,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryFixed.withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          child: Text(
                            'LIVE',
                            style: AppTypography.labelBold.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activeWorkout.session.name,
                            style: AppTypography.displayLg.copyWith(
                              color: AppColors.onBackground,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Track sets, reps, and weight in real time.',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 24),
                          _WorkoutSummaryCard(state: activeWorkout),
                          const SizedBox(height: 24),
                          if (activeWorkout.exercises.isEmpty)
                            Text(
                              'No exercises added yet. Start from your routine to populate this session.',
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            )
                          else
                            for (final sessionExercise
                                in activeWorkout.exercises) ...[
                              _ExerciseBlock(
                                title:
                                    sessionExercise.exercise?.name ??
                                    'Exercise',
                                badge:
                                    sessionExercise.exercise?.category ??
                                    'CUSTOM',
                                sets:
                                    activeWorkout.sets[sessionExercise.id] ??
                                    const [],
                              ),
                              if (sessionExercise !=
                                  activeWorkout.exercises.last)
                                const SizedBox(height: 16),
                            ],
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                await ref
                                    .read(activeWorkoutProvider.notifier)
                                    .completeWorkout();
                                if (context.mounted) {
                                  context.pop();
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryFixed,
                                foregroundColor: AppColors.onPrimaryFixed,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.check_circle_outline),
                              label: Text(
                                'COMPLETE WORKOUT',
                                style: AppTypography.labelBold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _EmptyWorkoutDetail extends StatelessWidget {
  final VoidCallback onBack;

  const _EmptyWorkoutDetail({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.fitness_center,
              size: 48,
              color: AppColors.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No active workout found.',
              style: AppTypography.headlineMd.copyWith(
                color: AppColors.onBackground,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start a workout from Home to create a local session.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: onBack, child: const Text('Back')),
          ],
        ),
      ),
    );
  }
}

class _WorkoutSummaryCard extends StatelessWidget {
  final ActiveWorkoutState state;

  const _WorkoutSummaryCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final totalSets = state.sets.values.fold<int>(
      0,
      (sum, sets) => sum + sets.length,
    );
    final totalVolume = state.sets.values
        .expand((sets) => sets)
        .fold<double>(0, (sum, set) => sum + (set.weight * set.reps));
    final duration = DateTime.now()
        .difference(state.session.startedAt)
        .inMinutes;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          _SummaryMetric(label: 'Duration', value: '${duration}m'),
          const SizedBox(width: 16),
          _SummaryMetric(
            label: 'Exercises',
            value: '${state.exercises.length}',
          ),
          const SizedBox(width: 16),
          _SummaryMetric(
            label: 'Volume',
            value: totalVolume == 0 ? '0' : totalVolume.toStringAsFixed(0),
          ),
          const SizedBox(width: 16),
          _SummaryMetric(label: 'Sets', value: '$totalSets'),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: AppTypography.labelBold.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTypography.statLg.copyWith(color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _ExerciseBlock extends StatelessWidget {
  final String title;
  final String badge;
  final List<dynamic> sets;

  const _ExerciseBlock({
    required this.title,
    required this.badge,
    required this.sets,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.headlineMd.copyWith(
                    color: AppColors.onBackground,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  badge.toUpperCase(),
                  style: AppTypography.labelBold.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (sets.isEmpty)
            Text(
              'No sets logged yet.',
              style: AppTypography.bodySm.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            )
          else
            for (final set in sets) ...[
              Text(
                'Set ${set.sequenceOrder + 1}   ${set.weight}kg × ${set.reps}',
                style: AppTypography.bodyLg.copyWith(
                  color: AppColors.onBackground,
                ),
              ),
              if (set != sets.last) const SizedBox(height: 6),
            ],
        ],
      ),
    );
  }
}
