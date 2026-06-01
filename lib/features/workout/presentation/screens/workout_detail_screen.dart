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
  const WorkoutDetailScreen({
    super.key,
    this.sessionId,
  });

  final String? sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (sessionId != null) {
      final sessionSnapshotAsync = ref.watch(
        workoutSessionSnapshotProvider(sessionId!),
      );
      return sessionSnapshotAsync.when(
        data: (snapshot) => _WorkoutDetailScaffold(snapshot: snapshot),
        loading: () => const Scaffold(
          backgroundColor: AppColors.surfaceContainerLowest,
          body: SafeArea(
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
        ),
        error: (error, stackTrace) => Scaffold(
          backgroundColor: AppColors.surfaceContainerLowest,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error loading workout: $error',
                  style: AppTypography.bodySm.copyWith(color: AppColors.error),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final activeWorkout = ref.watch(activeWorkoutProvider);
    return _WorkoutDetailScaffold(snapshot: activeWorkout);
  }
}

class _WorkoutDetailScaffold extends ConsumerWidget {
  const _WorkoutDetailScaffold({required this.snapshot});

  final ActiveWorkoutState? snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionSnapshot = snapshot;
    final isCompletedSession =
        sessionSnapshot?.session.completedAt != null;

    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest,
      body: SafeArea(
        bottom: false,
        child: sessionSnapshot == null
            ? const _EmptyWorkoutDetail()
            : Stack(
                children: [
                  Column(
                    children: [
                      _WorkoutHeader(title: sessionSnapshot.session.name),
                      Expanded(
                        child: ListView(
                          padding: EdgeInsets.fromLTRB(
                            20,
                            16,
                            20,
                            isCompletedSession ? 32 : 120,
                          ),
                          children: [
                            for (final sessionExercise
                                in sessionSnapshot.exercises) ...[
                              _ExerciseCard(
                                sessionExercise: sessionExercise,
                                sets:
                                    sessionSnapshot.sets[sessionExercise.id] ??
                                    const [],
                                isCompletedSession: isCompletedSession,
                              ),
                              if (sessionExercise !=
                                  sessionSnapshot.exercises.last)
                                const SizedBox(height: 16),
                            ],
                            if (sessionSnapshot.exercises.isEmpty)
                              const _EmptyExerciseListState(),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (!isCompletedSession)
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
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Sesion completada'),
                              ),
                            );
                            context.go('/home');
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
    required this.isCompletedSession,
  });

  final SessionExercise sessionExercise;
  final List<WorkoutSet> sets;
  final bool isCompletedSession;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(activeWorkoutProvider.notifier);
    final repository = ref.read(workoutRepositoryProvider);
    final exerciseName = sessionExercise.exercise?.name ?? 'Exercise';
    final exerciseId = sessionExercise.exerciseId;
    final canOpenHistory = exerciseId.isNotEmpty;
    final previousSet = sessionExercise.previousBestSet;
    final activeSetIndex = isCompletedSession
        ? -1
        : sets.indexWhere((set) => !set.isCompleted);
    final previousLabel = _buildPreviousLabel(
      previousSet: previousSet,
      fallbackWeightKg: sessionExercise.targetWeightKg,
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.3),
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
                    const SizedBox(height: 4),
                    Text(
                      previousLabel,
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.surfaceTint,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: canOpenHistory
                    ? () => context.push(
                        '/exercise-history?exerciseId=${Uri.encodeComponent(exerciseId)}&exerciseName=${Uri.encodeComponent(exerciseName)}',
                      )
                    : null,
                padding: const EdgeInsets.only(bottom: 8, left: 8),
                constraints: const BoxConstraints.tightFor(width: 40, height: 40),
                icon: Icon(
                  Icons.more_horiz,
                  color: canOpenHistory
                      ? AppColors.onSurfaceVariant
                      : AppColors.outlineVariant,
                ),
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
              isCompletedSession: isCompletedSession,
              onUpdate: (weight, reps) async {
                if (isCompletedSession) {
                  await repository.updateSet(
                    sets[index].copyWith(weight: weight, reps: reps),
                  );
                  return;
                }
                await notifier.updateSetValues(
                  sets[index].id,
                  sessionExercise.id,
                  weight,
                  reps,
                );
              },
              onToggleComplete: () async {
                if (isCompletedSession) {
                  await repository.updateSet(
                    sets[index].copyWith(
                      isCompleted: !sets[index].isCompleted,
                    ),
                  );
                  return;
                }
                await notifier.toggleSetCompleted(
                  sets[index].id,
                  sessionExercise.id,
                );
              },
            ),
            if (index < sets.length - 1) const SizedBox(height: 4),
          ],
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
    required this.isCompletedSession,
    required this.onUpdate,
    required this.onToggleComplete,
  });

  final WorkoutSet workoutSet;
  final int setNumber;
  final bool isActive;
  final bool isCompletedSession;
  final Future<void> Function(double weight, int reps) onUpdate;
  final Future<void> Function() onToggleComplete;

  @override
  State<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends State<_SetRow> {
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  late final FocusNode _weightFocusNode;
  late final FocusNode _repsFocusNode;

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(
      text: _formatWeight(widget.workoutSet.weight),
    );
    _repsController = TextEditingController(
      text: widget.workoutSet.reps == 0 ? '' : widget.workoutSet.reps.toString(),
    );
    _weightFocusNode = FocusNode()..addListener(_handleFocusChange);
    _repsFocusNode = FocusNode()..addListener(_handleFocusChange);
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
    _weightFocusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    _repsFocusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (_weightFocusNode.hasFocus || _repsFocusNode.hasFocus) {
      return;
    }
    _commitChanges();
  }

  Future<void> _commitChanges() async {
    final weight = double.tryParse(_weightController.text.replaceAll(',', '.')) ?? 0;
    final reps = int.tryParse(_repsController.text) ?? 0;
    if (weight == widget.workoutSet.weight && reps == widget.workoutSet.reps) {
      return;
    }
    await widget.onUpdate(weight, reps);
  }

  @override
  Widget build(BuildContext context) {
    final isCompleted = widget.workoutSet.isCompleted;
    final canEditHistory = widget.isCompletedSession;
    final canEditValues = canEditHistory || !isCompleted;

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
            opacity: canEditHistory ? 1 : (isCompleted ? 0.6 : 1),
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
                    focusNode: _weightFocusNode,
                    enabled: canEditValues,
                    active: widget.isActive,
                    placeholder: _formatWeight(widget.workoutSet.weight),
                    onSubmitted: (_) => _commitChanges(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SetInput(
                    controller: _repsController,
                    focusNode: _repsFocusNode,
                    enabled: canEditValues,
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
                      onTap: () async {
                        await _commitChanges();
                        await widget.onToggleComplete();
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Ink(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? AppColors.primaryFixed.withValues(alpha: 0.18)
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
                          isCompleted
                              ? Icons.check
                              : Icons.check_box_outline_blank_rounded,
                          size: 20,
                          color: isCompleted
                              ? AppColors.primaryFixed
                              : widget.isActive
                                  ? AppColors.primaryFixed
                                  : AppColors.onSurfaceVariant,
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
    required this.focusNode,
    required this.enabled,
    required this.active,
    required this.placeholder,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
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
        focusNode: focusNode,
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
