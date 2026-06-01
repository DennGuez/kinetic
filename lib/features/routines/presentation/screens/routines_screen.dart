import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../../workout/domain/entities/exercise_history_entry.dart';
import '../../../workout/domain/entities/workout_set.dart';
import '../../../workout/presentation/providers/workout_providers.dart';

class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({
    super.key,
    this.exerciseId,
    this.exerciseName,
  });

  final String? exerciseId;
  final String? exerciseName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolvedExerciseId = exerciseId;
    if (resolvedExerciseId == null || resolvedExerciseId.isEmpty) {
      return const _ExerciseHistoryScaffold(
        title: 'Exercise History',
        child: _InvalidHistoryState(),
      );
    }

    final historyAsync = ref.watch(exerciseHistoryProvider(resolvedExerciseId));

    return historyAsync.when(
      data: (history) {
        final resolvedTitle = exerciseName?.trim().isNotEmpty == true
            ? exerciseName!.trim()
            : history.isNotEmpty
            ? history.first.exerciseName
            : 'Exercise History';

        return _ExerciseHistoryScaffold(
          title: resolvedTitle,
          child: history.isEmpty
              ? const _EmptyHistoryState()
              : _ExerciseHistoryContent(history: history),
        );
      },
      loading: () => const _ExerciseHistoryScaffold(
        title: 'Exercise History',
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      error: (error, stackTrace) => _ExerciseHistoryScaffold(
        title: 'Exercise History',
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Error loading history: $error',
              style: AppTypography.bodySm.copyWith(color: AppColors.error),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExerciseHistoryScaffold extends StatelessWidget {
  const _ExerciseHistoryScaffold({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 40,
                      height: 40,
                    ),
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: AppColors.primaryFixed,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.displayLg.copyWith(
                        color: AppColors.onBackground,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExerciseHistoryContent extends StatelessWidget {
  const _ExerciseHistoryContent({required this.history});

  final List<ExerciseHistoryEntry> history;

  @override
  Widget build(BuildContext context) {
    final bestSet = history
        .map((entry) => entry.bestSet)
        .whereType<WorkoutSet>()
        .fold<WorkoutSet?>(null, (currentBest, candidate) {
          if (currentBest == null) {
            return candidate;
          }
          if (candidate.weight > currentBest.weight) {
            return candidate;
          }
          if (candidate.weight == currentBest.weight &&
              candidate.reps > currentBest.reps) {
            return candidate;
          }
          return currentBest;
        });
    final totalVolume = history.fold<double>(
      0,
      (sum, entry) => sum + entry.totalVolume,
    );

    return ListView(
      children: [
        _HistorySummaryCard(
          sessionCount: history.length,
          bestSet: bestSet,
          totalVolume: totalVolume,
          lastCompletedAt: history.first.completedAt,
        ),
        const SizedBox(height: 20),
        for (var index = 0; index < history.length; index++) ...[
          _HistoryEntryCard(entry: history[index]),
          if (index < history.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _HistorySummaryCard extends StatelessWidget {
  const _HistorySummaryCard({
    required this.sessionCount,
    required this.bestSet,
    required this.totalVolume,
    required this.lastCompletedAt,
  });

  final int sessionCount;
  final WorkoutSet? bestSet;
  final double totalVolume;
  final DateTime lastCompletedAt;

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
          Text(
            'History Summary',
            style: AppTypography.headlineMd.copyWith(
              color: AppColors.onBackground,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: 'Sessions',
                  value: '$sessionCount',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryMetric(
                  label: 'Best Set',
                  value: bestSet == null
                      ? '-'
                      : '${_formatWeight(bestSet!.weight)}kg x ${bestSet!.reps}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: 'Volume',
                  value: '${totalVolume.round()} kg',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryMetric(
                  label: 'Last Session',
                  value: _formatDate(lastCompletedAt),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: AppTypography.labelBold.copyWith(
              color: AppColors.onSurfaceVariant,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTypography.bodyLg.copyWith(color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _HistoryEntryCard extends StatelessWidget {
  const _HistoryEntryCard({required this.entry});

  final ExerciseHistoryEntry entry;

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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.sessionName,
                      style: AppTypography.headlineMd.copyWith(
                        color: AppColors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDate(entry.completedAt),
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${entry.setCount} sets',
                style: AppTypography.labelBold.copyWith(
                  color: AppColors.primaryFixed,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var index = 0; index < entry.sets.length; index++)
                _SetChip(
                  index: index + 1,
                  workoutSet: entry.sets[index],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SetChip extends StatelessWidget {
  const _SetChip({
    required this.index,
    required this.workoutSet,
  });

  final int index;
  final WorkoutSet workoutSet;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHighest.withValues(alpha: 0.32),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: workoutSet.isCompleted
              ? AppColors.primaryFixed.withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Text(
        'Set $index · ${_formatWeight(workoutSet.weight)}kg x ${workoutSet.reps}',
        style: AppTypography.bodySm.copyWith(
          color: workoutSet.isCompleted
              ? AppColors.primaryFixed
              : AppColors.onSurface,
        ),
      ),
    );
  }
}

class _EmptyHistoryState extends StatelessWidget {
  const _EmptyHistoryState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.insights_outlined,
              size: 48,
              color: AppColors.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No workout history yet.',
              style: AppTypography.headlineMd.copyWith(
                color: AppColors.onBackground,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Complete this exercise in a workout and its sessions will appear here.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvalidHistoryState extends StatelessWidget {
  const _InvalidHistoryState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'Exercise history is not available for this item.',
        style: AppTypography.bodySm.copyWith(
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }
}

String _formatDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

String _formatWeight(double weight) {
  if (weight == weight.roundToDouble()) {
    return weight.toInt().toString();
  }
  return weight.toStringAsFixed(1);
}
