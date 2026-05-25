import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../domain/entities/session_exercise.dart';
import '../../domain/entities/workout_set.dart';
import '../providers/workout_providers.dart';
import '../../../home/presentation/widgets/start_workout_fab.dart';

class WorkoutDetailScreen extends ConsumerWidget {
  const WorkoutDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeWorkout = ref.watch(activeWorkoutProvider);

    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest,
      body: SafeArea(
        bottom: false,
        child: activeWorkout == null
            ? const _EmptyWorkoutDetail()
            : Stack(
                children: [
                  Column(
                    children: [
                      _WorkoutHeader(title: activeWorkout.session.name),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                          children: [
                            for (final sessionExercise
                                in activeWorkout.exercises) ...[
                              _ExerciseCard(
                                sessionExercise: sessionExercise,
                                sets:
                                    activeWorkout.sets[sessionExercise.id] ??
                                    const [],
                              ),
                              if (sessionExercise !=
                                  activeWorkout.exercises.last)
                                const SizedBox(height: 16),
                            ],
                            if (activeWorkout.exercises.isEmpty)
                              const _EmptyExerciseListState(),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _FinishWorkoutBar(
                      onPressed: () async {
                        await ref
                            .read(activeWorkoutProvider.notifier)
                            .completeWorkout();
                        if (context.mounted) {
                          context.pop();
                        }
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _WorkoutHeader extends StatelessWidget {
  const _WorkoutHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest.withValues(alpha: 0.92),
        border: Border(
          bottom: BorderSide(color: AppColors.surfaceContainer.withValues(alpha: 1)),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.pop(),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            alignment: Alignment.centerLeft,
            icon: const Icon(
              Icons.arrow_back_ios_new,
              color: AppColors.primaryFixed,
              size: 24,
            ),
          ),
          Expanded(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.headlineMd.copyWith(color: AppColors.primary),
            ),
          ),
          IconButton(
            onPressed: () {},
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            alignment: Alignment.centerRight,
            icon: const Icon(
              Icons.timer_outlined,
              color: AppColors.primaryFixed,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyWorkoutDetail extends StatelessWidget {
  const _EmptyWorkoutDetail();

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
              'Start a workout from Home to create a live session.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            const StartWorkoutFab(fullWidth: true),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyExerciseListState extends StatelessWidget {
  const _EmptyExerciseListState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Text(
        'No exercises added yet. Start from your routine to populate this session.',
        style: AppTypography.bodySm.copyWith(
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ExerciseCard extends ConsumerWidget {
  const _ExerciseCard({
    required this.sessionExercise,
    required this.sets,
  });

  final SessionExercise sessionExercise;
  final List<WorkoutSet> sets;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(activeWorkoutProvider.notifier);
    final exerciseName = sessionExercise.exercise?.name ?? 'Exercise';
    final previousSet = sessionExercise.previousBestSet;
    final activeSetIndex = sets.indexWhere((set) => !set.isCompleted);
    final prescription = _buildPrescriptionSummary(sessionExercise);
    final isExerciseCompleted = sessionExercise.isCompleted;
    final previousLabel = _buildPreviousLabel(
      previousSet: previousSet,
      fallbackWeightKg: sessionExercise.targetWeightKg,
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isExerciseCompleted
              ? AppColors.primaryFixed.withValues(alpha: 0.45)
              : AppColors.outlineVariant.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exerciseName,
                      style: AppTypography.headlineMd.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    if (isExerciseCompleted) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryFixed.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'COMPLETED',
                          style: AppTypography.labelBold.copyWith(
                            color: AppColors.primaryFixed,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      previousLabel,
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.surfaceTint,
                      ),
                    ),
                    if (prescription != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        prescription,
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                isExerciseCompleted
                    ? Icons.check_circle_rounded
                    : Icons.fitness_center,
                color: isExerciseCompleted
                    ? AppColors.primaryFixed
                    : AppColors.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: 16),
          const _SetTableHeader(),
          const SizedBox(height: 4),
          for (var index = 0; index < sets.length; index++) ...[
            _SetRow(
              workoutSet: sets[index],
              setNumber: index + 1,
              isActive: activeSetIndex == index,
              onUpdate: (weight, reps) async {
                await notifier.updateSetValues(
                  sets[index].id,
                  sessionExercise.id,
                  weight,
                  reps,
                );
              },
              onToggleComplete: () async {
                await notifier.toggleSetCompleted(
                  sets[index].id,
                  sessionExercise.id,
                );
              },
            ),
            if (index < sets.length - 1) const SizedBox(height: 4),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () async {
                final lastSet = sets.isNotEmpty ? sets.last : null;
                await notifier.addSet(
                  sessionExercise.id,
                  lastSet?.weight ?? 0,
                  lastSet?.reps ?? 0,
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryFixed,
                side: BorderSide(
                  color: AppColors.primaryFixed.withValues(alpha: 0.2),
                ),
                backgroundColor: AppColors.primaryFixed.withValues(alpha: 0.05),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: Text(
                'ADD SET',
                style: AppTypography.labelBold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetTableHeader extends StatelessWidget {
  const _SetTableHeader();

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.labelBold.copyWith(
      color: AppColors.onSurfaceVariant,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          SizedBox(width: 40, child: Text('SET', textAlign: TextAlign.center, style: style)),
          Expanded(child: Text('KG', textAlign: TextAlign.center, style: style)),
          Expanded(child: Text('REPS', textAlign: TextAlign.center, style: style)),
          const SizedBox(
            width: 48,
            child: Icon(
              Icons.check,
              size: 16,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SetRow extends StatefulWidget {
  const _SetRow({
    required this.workoutSet,
    required this.setNumber,
    required this.isActive,
    required this.onUpdate,
    required this.onToggleComplete,
  });

  final WorkoutSet workoutSet;
  final int setNumber;
  final bool isActive;
  final Future<void> Function(double weight, int reps) onUpdate;
  final Future<void> Function() onToggleComplete;

  @override
  State<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends State<_SetRow> {
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(
      text: _formatWeight(widget.workoutSet.weight),
    );
    _repsController = TextEditingController(
      text: widget.workoutSet.reps == 0 ? '' : widget.workoutSet.reps.toString(),
    );
  }

  @override
  void didUpdateWidget(covariant _SetRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workoutSet.weight != widget.workoutSet.weight) {
      _weightController.text = _formatWeight(widget.workoutSet.weight);
    }
    if (oldWidget.workoutSet.reps != widget.workoutSet.reps) {
      _repsController.text =
          widget.workoutSet.reps == 0 ? '' : widget.workoutSet.reps.toString();
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    _repsController.dispose();
    super.dispose();
  }

  Future<void> _commitChanges() async {
    final weight = double.tryParse(_weightController.text.replaceAll(',', '.')) ?? 0;
    final reps = int.tryParse(_repsController.text) ?? 0;
    await widget.onUpdate(weight, reps);
  }

  @override
  Widget build(BuildContext context) {
    final isCompleted = widget.workoutSet.isCompleted;

    return Stack(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: widget.isActive
                ? AppColors.surfaceContainerHighest.withValues(alpha: 0.3)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: widget.isActive
                ? Border.all(color: AppColors.primaryFixed.withValues(alpha: 0.2))
                : null,
          ),
          child: Opacity(
            opacity: isCompleted ? 0.6 : 1,
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  child: Center(
                    child: widget.isActive
                        ? Text(
                            '${widget.setNumber}',
                            style: AppTypography.labelBold.copyWith(
                              color: AppColors.primaryFixed,
                            ),
                          )
                        : Container(
                            width: 24,
                            height: 24,
                            decoration: isCompleted
                                ? BoxDecoration(
                                    color: AppColors.surfaceContainerHigh,
                                    borderRadius: BorderRadius.circular(999),
                                  )
                                : null,
                            alignment: Alignment.center,
                            child: Text(
                              '${widget.setNumber}',
                              style: AppTypography.labelBold.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                  ),
                ),
                Expanded(
                  child: _SetInput(
                    controller: _weightController,
                    enabled: !isCompleted,
                    active: widget.isActive,
                    placeholder: _formatWeight(widget.workoutSet.weight),
                    onSubmitted: (_) => _commitChanges(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SetInput(
                    controller: _repsController,
                    enabled: !isCompleted,
                    active: widget.isActive,
                    placeholder: widget.workoutSet.reps == 0
                        ? '-'
                        : widget.workoutSet.reps.toString(),
                    onSubmitted: (_) => _commitChanges(),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 48,
                  child: Center(
                    child: InkWell(
                      onTap: widget.onToggleComplete,
                      borderRadius: BorderRadius.circular(8),
                      child: Ink(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? AppColors.primaryFixed
                              : AppColors.surfaceContainer,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isCompleted
                                ? AppColors.primaryFixed
                                : widget.isActive
                                    ? AppColors.primaryFixed
                                    : AppColors.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Icon(
                          Icons.check,
                          size: 20,
                          color: isCompleted
                              ? AppColors.onPrimaryFixed
                              : Colors.transparent,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (widget.isActive)
          Positioned(
            left: 0,
            top: 6,
            bottom: 6,
            child: Container(
              width: 4,
              decoration: BoxDecoration(
                color: AppColors.primaryFixed,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
      ],
    );
  }
}

class _SetInput extends StatelessWidget {
  const _SetInput({
    required this.controller,
    required this.enabled,
    required this.active,
    required this.placeholder,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool active;
  final String placeholder;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final borderColor = active
        ? AppColors.primaryFixed
        : AppColors.outlineVariant.withValues(alpha: enabled ? 0.3 : 0);

    return SizedBox(
      height: 48,
      child: TextField(
        controller: controller,
        enabled: enabled,
        onSubmitted: onSubmitted,
        textAlign: TextAlign.center,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: AppTypography.bodyLg.copyWith(
          color: enabled ? AppColors.primary : AppColors.onSurfaceVariant,
        ),
        decoration: InputDecoration(
          hintText: placeholder,
          hintStyle: AppTypography.bodyLg.copyWith(
            color: AppColors.surfaceVariant,
          ),
          contentPadding: EdgeInsets.zero,
          filled: true,
          fillColor: enabled
              ? AppColors.surfaceContainerLowest
              : AppColors.surfaceContainerHighest.withValues(alpha: 0.2),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.primaryFixed),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _FinishWorkoutBar extends StatelessWidget {
  const _FinishWorkoutBar({required this.onPressed});

  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.surfaceContainerLowest.withValues(alpha: 0),
            AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
            AppColors.surfaceContainerLowest,
          ],
        ),
      ),
      child: SizedBox(
        height: 56,
        width: double.infinity,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryFixed,
            foregroundColor: AppColors.onPrimaryFixed,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'FINISH WORKOUT',
                style: AppTypography.labelBold,
              ),
              const SizedBox(width: 8),
              const Icon(Icons.flag_outlined, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatWeight(double weight) {
  if (weight == weight.roundToDouble()) {
    return weight.toInt().toString();
  }
  return weight.toStringAsFixed(1);
}

String? _buildPrescriptionSummary(SessionExercise sessionExercise) {
  if (sessionExercise.targetSets <= 0 &&
      sessionExercise.targetWeightKg == null &&
      sessionExercise.restSeconds == null) {
    return null;
  }

  final parts = <String>[];
  if (sessionExercise.targetSets > 0) {
    parts.add('${sessionExercise.targetSets} sets');
  }
  if (sessionExercise.targetWeightKg != null) {
    parts.add('${_formatWeight(sessionExercise.targetWeightKg!)}kg');
  }
  if (sessionExercise.restSeconds != null) {
    parts.add('${sessionExercise.restSeconds}s rest');
  }

  if (parts.isEmpty) {
    return null;
  }
  return 'Planned: ${parts.join(' · ')}';
}

String _buildPreviousLabel({
  required WorkoutSet? previousSet,
  required double? fallbackWeightKg,
}) {
  if (previousSet != null) {
    return 'Previous: ${_formatWeight(previousSet.weight)}kg x ${previousSet.reps}';
  }
  if (fallbackWeightKg != null && fallbackWeightKg > 0) {
    return 'Previous: Start at ${_formatWeight(fallbackWeightKg)}kg';
  }
  return 'Previous: No workout history yet';
}
