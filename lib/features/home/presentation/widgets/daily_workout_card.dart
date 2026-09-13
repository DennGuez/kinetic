import 'package:flutter/material.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../../workout/presentation/providers/workout_providers.dart';

class DailyWorkoutCard extends StatefulWidget {
  final String dayName;
  final String workoutName;
  final WeeklyWorkoutCardState state;
  final VoidCallback? onTap;
  final bool isSelected;
  final bool isEmptyRoutineDay;

  const DailyWorkoutCard({
    super.key,
    required this.dayName,
    required this.workoutName,
    required this.state,
    this.onTap,
    this.isSelected = false,
    this.isEmptyRoutineDay = false,
  });

  @override
  State<DailyWorkoutCard> createState() => _DailyWorkoutCardState();
}

class _DailyWorkoutCardState extends State<DailyWorkoutCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );

    if (widget.state == WeeklyWorkoutCardState.current) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant DailyWorkoutCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state == WeeklyWorkoutCardState.current) {
      _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = switch (widget.state) {
      WeeklyWorkoutCardState.completed => _CompletedDailyWorkoutCard(
        dayName: widget.dayName,
        workoutName: widget.workoutName,
        isEmptyRoutineDay: widget.isEmptyRoutineDay,
      ),
      WeeklyWorkoutCardState.current => _CurrentDailyWorkoutCard(
        dayName: widget.dayName,
        workoutName: widget.workoutName,
        pulseController: _pulseController,
        isEmptyRoutineDay: widget.isEmptyRoutineDay,
      ),
      WeeklyWorkoutCardState.pending => _PendingDailyWorkoutCard(
        dayName: widget.dayName,
        workoutName: widget.workoutName,
        isEmptyRoutineDay: widget.isEmptyRoutineDay,
      ),
    };

    final decoratedChild = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: widget.isSelected
            ? Border.all(color: AppColors.primaryFixed, width: 2)
            : null,
        boxShadow: widget.isSelected
            ? [
                BoxShadow(
                  color: AppColors.primaryFixed.withValues(alpha: 0.18),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: child,
    );

    if (widget.onTap == null) {
      return decoratedChild;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(12),
        child: decoratedChild,
      ),
    );
  }
}

class _CompletedDailyWorkoutCard extends StatelessWidget {
  final String dayName;
  final String workoutName;
  final bool isEmptyRoutineDay;

  const _CompletedDailyWorkoutCard({
    required this.dayName,
    required this.workoutName,
    required this.isEmptyRoutineDay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryFixed.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle,
              color: AppColors.primaryFixed,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dayName.toUpperCase(),
                  style: AppTypography.labelBold.copyWith(
                    color: AppColors.surfaceTint,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(workoutName, style: AppTypography.headlineMd),
                if (isEmptyRoutineDay) ...[
                  const SizedBox(height: 4),
                  Text(
                    'No exercises yet',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentDailyWorkoutCard extends StatelessWidget {
  final String dayName;
  final String workoutName;
  final AnimationController pulseController;
  final bool isEmptyRoutineDay;

  const _CurrentDailyWorkoutCard({
    required this.dayName,
    required this.workoutName,
    required this.pulseController,
    required this.isEmptyRoutineDay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryFixed.withValues(alpha: 0.4),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.outlineVariant, width: 2),
            ),
            child: const Icon(
              Icons.radio_button_unchecked,
              color: AppColors.outlineVariant,
              size: 20,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      dayName.toUpperCase(),
                      style: AppTypography.labelBold.copyWith(
                        color: AppColors.primaryFixed,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FadeTransition(
                      opacity: Tween<double>(
                        begin: 0.4,
                        end: 1,
                      ).animate(pulseController),
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryFixed,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(workoutName, style: AppTypography.headlineMd),
                if (isEmptyRoutineDay) ...[
                  const SizedBox(height: 4),
                  Text(
                    'No exercises yet',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingDailyWorkoutCard extends StatelessWidget {
  final String dayName;
  final String workoutName;
  final bool isEmptyRoutineDay;

  const _PendingDailyWorkoutCard({
    required this.dayName,
    required this.workoutName,
    required this.isEmptyRoutineDay,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.7,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.outline),
              ),
              child: const Icon(
                Icons.radio_button_unchecked,
                color: AppColors.outline,
                size: 20,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dayName.toUpperCase(),
                    style: AppTypography.labelBold.copyWith(
                      color: AppColors.onSurfaceVariant,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(workoutName, style: AppTypography.headlineMd),
                  if (isEmptyRoutineDay) ...[
                    const SizedBox(height: 4),
                    Text(
                      'No exercises yet',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
