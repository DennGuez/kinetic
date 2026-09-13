import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../domain/entities/session_exercise.dart';
import '../../domain/entities/workout_session.dart';
import '../../domain/entities/workout_set.dart';
import '../providers/workout_providers.dart';
import '../../../home/presentation/widgets/start_workout_fab.dart';

class WorkoutDetailScreen extends ConsumerWidget {
  const WorkoutDetailScreen({super.key, this.sessionId});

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

class _WorkoutDetailScaffold extends ConsumerStatefulWidget {
  const _WorkoutDetailScaffold({required this.snapshot});

  final ActiveWorkoutState? snapshot;

  @override
  ConsumerState<_WorkoutDetailScaffold> createState() =>
      _WorkoutDetailScaffoldState();
}

class _WorkoutDetailScaffoldState
    extends ConsumerState<_WorkoutDetailScaffold> {
  ActiveWorkoutState? _lastVisibleSnapshot;
  bool _isFinishingWorkout = false;
  bool _isDiscardingWorkout = false;
  late final ActiveWorkoutNotifier _activeWorkoutNotifier;

  @override
  void dispose() {
    final snapshot = _lastVisibleSnapshot;
    if (!_isFinishingWorkout &&
        !_isDiscardingWorkout &&
        widget.snapshot?.session.completedAt == null &&
        snapshot != null) {
      _activeWorkoutNotifier.pauseWorkoutTimer(snapshot.session.id);
    }
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _activeWorkoutNotifier = ref.read(activeWorkoutProvider.notifier);
    _lastVisibleSnapshot = widget.snapshot;
  }

  @override
  void didUpdateWidget(covariant _WorkoutDetailScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.snapshot != null) {
      _lastVisibleSnapshot = widget.snapshot;
    }
  }

  Future<void> _handleFinishWorkout(ActiveWorkoutState sessionSnapshot) async {
    if (_isFinishingWorkout || _isDiscardingWorkout) {
      return;
    }

    setState(() {
      _isFinishingWorkout = true;
      _lastVisibleSnapshot = sessionSnapshot;
    });

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    ref
        .read(restTimerProvider.notifier)
        .cancelForSession(sessionSnapshot.session.id);

    try {
      await ref.read(activeWorkoutProvider.notifier).completeWorkout();
      if (!mounted) {
        return;
      }

      await _showWorkoutCompletedFeedback(context);
      if (mounted) {
        router.go('/home');
      }
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isFinishingWorkout = false;
      });
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not finish workout. Try again.')),
      );
    }
  }

  Future<void> _handleDiscardWorkout(ActiveWorkoutState sessionSnapshot) async {
    if (_isFinishingWorkout || _isDiscardingWorkout) {
      return;
    }

    final shouldDiscard = await _showDiscardWorkoutConfirmation(context);
    if (shouldDiscard != true || !mounted) {
      return;
    }

    setState(() {
      _isDiscardingWorkout = true;
      _lastVisibleSnapshot = sessionSnapshot;
    });

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    ref
        .read(restTimerProvider.notifier)
        .cancelForSession(sessionSnapshot.session.id);

    try {
      await ref.read(activeWorkoutProvider.notifier).cancelWorkout();
      if (mounted) {
        router.go('/home');
      }
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isDiscardingWorkout = false;
      });
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not discard workout. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionSnapshot =
        widget.snapshot ??
        (_isFinishingWorkout || _isDiscardingWorkout
            ? _lastVisibleSnapshot
            : null);
    final isCompletedSession = sessionSnapshot?.session.completedAt != null;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    if (sessionSnapshot != null) {
      ref.listen<RestTimerViewState?>(
        sessionRestTimerProvider((
          sessionId: sessionSnapshot.session.id,
          isCompleted: isCompletedSession,
        )),
        (previous, next) {
          final hasJustFinished =
              next != null &&
              next.isFinished &&
              !next.hasAlerted &&
              (previous == null || !previous.isFinished);
          if (!hasJustFinished) {
            return;
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            HapticFeedback.mediumImpact();
            ref.read(restTimerProvider.notifier).markAlerted();
          });
        },
      );
    }

    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest,
      body: SafeArea(
        bottom: false,
        child: sessionSnapshot == null
            ? const _EmptyWorkoutDetail()
            : Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  Column(
                    children: [
                      _WorkoutHeader(session: sessionSnapshot.session),
                      _RestTimerBanner(
                        sessionId: sessionSnapshot.session.id,
                        isCompletedSession: isCompletedSession,
                      ),
                      Expanded(
                        child: ClipRect(
                          child: ListView(
                            clipBehavior: Clip.hardEdge,
                            padding: EdgeInsets.fromLTRB(
                              20,
                              16,
                              20,
                              isCompletedSession ? 32 : 172 + bottomPadding,
                            ),
                            children: [
                              for (final sessionExercise
                                  in sessionSnapshot.exercises) ...[
                                _ExerciseCard(
                                  sessionId: sessionSnapshot.session.id,
                                  sessionExercise: sessionExercise,
                                  sets:
                                      sessionSnapshot.sets[sessionExercise
                                          .id] ??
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
                      ),
                    ],
                  ),
                  if (!isCompletedSession)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _FinishWorkoutBar(
                        isLoading: _isFinishingWorkout,
                        isDiscarding: _isDiscardingWorkout,
                        onDiscardPressed:
                            _isFinishingWorkout || _isDiscardingWorkout
                            ? null
                            : () => _handleDiscardWorkout(sessionSnapshot),
                        onPressed: _isFinishingWorkout || _isDiscardingWorkout
                            ? null
                            : () => _handleFinishWorkout(sessionSnapshot),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _WorkoutHeader extends StatelessWidget {
  const _WorkoutHeader({required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLowest.withValues(alpha: 0.98),
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.98),
          border: Border(
            bottom: BorderSide(
              color: AppColors.surfaceContainer.withValues(alpha: 1),
            ),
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
                session.name,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTypography.headlineMd.copyWith(
                  color: AppColors.primary,
                ),
              ),
            ),
            SizedBox(
              width: 84,
              child: Align(
                alignment: Alignment.centerRight,
                child: _SessionElapsedChip(session: session),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionElapsedChip extends ConsumerWidget {
  const _SessionElapsedChip({required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final elapsed = ref.watch(
      sessionElapsedProvider((
        startedAt: session.startedAt,
        activeDurationSeconds: session.activeDurationSeconds,
        timerStartedAt: session.timerStartedAt,
        completedAt: session.completedAt,
      )),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Text(
        _formatElapsed(elapsed),
        style: AppTypography.labelBold.copyWith(
          color: AppColors.primaryFixed,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _RestTimerBanner extends ConsumerWidget {
  const _RestTimerBanner({
    required this.sessionId,
    required this.isCompletedSession,
  });

  final String sessionId;
  final bool isCompletedSession;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timerState = ref.watch(
      sessionRestTimerProvider((
        sessionId: sessionId,
        isCompleted: isCompletedSession,
      )),
    );
    if (timerState == null) {
      return const SizedBox.shrink();
    }

    final isFinished = timerState.isFinished;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isFinished
              ? AppColors.primaryFixed.withValues(alpha: 0.18)
              : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isFinished
                ? AppColors.primaryFixed
                : AppColors.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isFinished
                      ? Icons.notifications_active
                      : Icons.timer_outlined,
                  size: 18,
                  color: isFinished
                      ? AppColors.primaryFixed
                      : AppColors.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  isFinished
                      ? 'Rest finished · Ready'
                      : 'Rest · ${_formatCountdown(timerState.remainingSeconds)}',
                  style: AppTypography.labelBold.copyWith(
                    color: isFinished
                        ? AppColors.primaryFixed
                        : AppColors.onBackground,
                  ),
                ),
              ],
            ),
            if (!isFinished) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: timerState.progress,
                  minHeight: 6,
                  backgroundColor: AppColors.surfaceContainerHigh,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primaryFixed,
                  ),
                ),
              ),
            ],
          ],
        ),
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
      child: Text(
        'No exercises added yet. Start from your routine to populate this session.',
        style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant),
      ),
    );
  }
}

class _ExerciseCard extends ConsumerWidget {
  const _ExerciseCard({
    required this.sessionId,
    required this.sessionExercise,
    required this.sets,
    required this.isCompletedSession,
  });

  final String sessionId;
  final SessionExercise sessionExercise;
  final List<WorkoutSet> sets;
  final bool isCompletedSession;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(activeWorkoutProvider.notifier);
    final repository = ref.read(workoutRepositoryProvider);
    final restTimerNotifier = ref.read(restTimerProvider.notifier);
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
                constraints: const BoxConstraints.tightFor(
                  width: 40,
                  height: 40,
                ),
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
                    sets[index].copyWith(isCompleted: !sets[index].isCompleted),
                  );
                  return;
                }
                final nextCompleted = !sets[index].isCompleted;
                await notifier.toggleSetCompleted(
                  sets[index].id,
                  sessionExercise.id,
                );
                if (nextCompleted) {
                  final restSeconds = sessionExercise.restSeconds ?? 0;
                  if (restSeconds > 0) {
                    restTimerNotifier.start(
                      sessionId: sessionId,
                      sessionExerciseId: sessionExercise.id,
                      setId: sets[index].id,
                      durationSeconds: restSeconds,
                    );
                  } else {
                    restTimerNotifier.cancel();
                  }
                } else {
                  restTimerNotifier.cancelForSet(
                    sessionId: sessionId,
                    sessionExerciseId: sessionExercise.id,
                    setId: sets[index].id,
                  );
                }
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
          SizedBox(
            width: 40,
            child: Text('SET', textAlign: TextAlign.center, style: style),
          ),
          Expanded(
            child: Text('KG', textAlign: TextAlign.center, style: style),
          ),
          Expanded(
            child: Text('REPS', textAlign: TextAlign.center, style: style),
          ),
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
      text: widget.workoutSet.reps == 0
          ? ''
          : widget.workoutSet.reps.toString(),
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
      _repsController.text = widget.workoutSet.reps == 0
          ? ''
          : widget.workoutSet.reps.toString();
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
    final weight =
        double.tryParse(_weightController.text.replaceAll(',', '.')) ?? 0;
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
      clipBehavior: Clip.hardEdge,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: widget.isActive
                ? AppColors.surfaceContainerHighest.withValues(alpha: 0.3)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: widget.isActive
                ? Border.all(
                    color: AppColors.primaryFixed.withValues(alpha: 0.2),
                  )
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
                                : AppColors.outlineVariant.withValues(
                                    alpha: 0.5,
                                  ),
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
  const _FinishWorkoutBar({
    required this.onPressed,
    required this.onDiscardPressed,
    this.isLoading = false,
    this.isDiscarding = false,
  });

  final Future<void> Function()? onPressed;
  final Future<void> Function()? onDiscardPressed;
  final bool isLoading;
  final bool isDiscarding;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 24, 20, 20 + bottomPadding),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 44,
            width: double.infinity,
            child: TextButton.icon(
              onPressed: onDiscardPressed,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.onSurfaceVariant,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: AppColors.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
              ),
              icon: isDiscarding
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.onSurfaceVariant,
                      ),
                    )
                  : const Icon(Icons.delete_outline_rounded, size: 18),
              label: Text(
                isDiscarding ? 'DISCARDING...' : 'DISCARD WORKOUT',
                style: AppTypography.labelBold,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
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
                  if (isLoading) ...[
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.onPrimaryFixed,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('FINISHING...', style: AppTypography.labelBold),
                  ] else ...[
                    Text('FINISH WORKOUT', style: AppTypography.labelBold),
                    const SizedBox(width: 8),
                    const Icon(Icons.flag_outlined, size: 20),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool?> _showDiscardWorkoutConfirmation(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: AppColors.surfaceContainer,
        title: Text(
          'Discard workout?',
          style: AppTypography.headlineMd.copyWith(color: AppColors.primary),
        ),
        content: Text(
          'This will delete this active workout and it will not count toward your week.',
          style: AppTypography.bodySm.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Keep workout',
              style: AppTypography.labelBold.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Discard',
              style: AppTypography.labelBold.copyWith(color: AppColors.error),
            ),
          ),
        ],
      );
    },
  );
}

Future<void> _showWorkoutCompletedFeedback(BuildContext context) {
  final navigator = Navigator.of(context, rootNavigator: true);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Workout completed',
    barrierColor: Colors.black.withValues(alpha: 0.6),
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      Future<void>.delayed(const Duration(milliseconds: 1400), () {
        if (navigator.mounted && navigator.canPop()) {
          navigator.pop();
        }
      });

      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: _WorkoutCompletedCard(),
        ),
      );
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.88, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _WorkoutCompletedCard extends StatefulWidget {
  const _WorkoutCompletedCard();

  @override
  State<_WorkoutCompletedCard> createState() => _WorkoutCompletedCardState();
}

class _WorkoutCompletedCardState extends State<_WorkoutCompletedCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulse = Tween<double>(
      begin: 0.96,
      end: 1.04,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.primaryFixed.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryFixed.withValues(alpha: 0.18),
            blurRadius: 28,
            offset: const Offset(0, 16),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScaleTransition(
            scale: _pulse,
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AppColors.primaryFixed, AppColors.primary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryFixed.withValues(alpha: 0.4),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 42,
                color: AppColors.onPrimaryFixed,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Sesion completada',
            textAlign: TextAlign.center,
            style: AppTypography.headlineMd.copyWith(
              color: AppColors.primary,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Buen trabajo. Tu progreso ya quedó guardado.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySm.copyWith(
              color: AppColors.onSurfaceVariant,
              decoration: TextDecoration.none,
            ),
          ),
        ],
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

String _formatCountdown(int totalSeconds) {
  final safeSeconds = totalSeconds < 0 ? 0 : totalSeconds;
  final minutes = safeSeconds ~/ 60;
  final seconds = safeSeconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}

String _formatElapsed(Duration duration) {
  final totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;

  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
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
