import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../../workout/presentation/providers/workout_providers.dart';

class StartWorkoutFab extends ConsumerWidget {
  const StartWorkoutFab({
    super.key,
    this.margin,
    this.fullWidth = false,
    this.selectedCard,
    this.onWorkoutStarted,
  });

  final EdgeInsetsGeometry? margin;
  final bool fullWidth;
  final WeeklyWorkoutCardViewModel? selectedCard;
  final VoidCallback? onWorkoutStarted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeWorkout = ref.watch(activeWorkoutProvider);
    final hasActiveWorkout = activeWorkout != null;

    return Container(
      width: fullWidth ? double.infinity : null,
      height: 56,
      margin: margin,
      child: ElevatedButton(
        onPressed: () async {
          if (!hasActiveWorkout) {
            if (selectedCard?.routineDayId == null) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Select a workout card from your weekly plan first.',
                    ),
                  ),
                );
              }
              return;
            }

            final card = selectedCard!;
            if (card.isCompleted) {
              onWorkoutStarted?.call();
              if (context.mounted) {
                context.push(
                  '/workout-detail?sessionId=${Uri.encodeComponent(card.completedSessionId!)}',
                );
              }
              return;
            }

            if (card.isEmptyRoutineDay) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Add exercises to ${card.workoutName} before starting.',
                    ),
                    action: SnackBarAction(
                      label: 'Edit routine',
                      onPressed: () {
                        if (context.mounted) {
                          context.push('/edit-routine');
                        }
                      },
                    ),
                  ),
                );
              }
              return;
            }

            await ref
                .read(activeWorkoutProvider.notifier)
                .startWorkoutFromRoutineDay(card.routineDayId!);
            onWorkoutStarted?.call();
            if (context.mounted) {
              context.push('/workout-detail');
            }
            return;
          }

          if (context.mounted) {
            await ref
                .read(activeWorkoutProvider.notifier)
                .resumeWorkoutTimer(activeWorkout.session.id);
          }
          if (context.mounted) {
            context.push('/workout-detail');
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryFixed,
          foregroundColor: AppColors.onPrimaryFixed,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Colors.white24),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          minimumSize: Size(fullWidth ? double.infinity : 0, 56),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasActiveWorkout
                  ? Icons.play_circle_fill
                  : selectedCard?.isCompleted == true
                  ? Icons.visibility_rounded
                  : Icons.play_arrow_rounded,
            ),
            const SizedBox(width: 8),
            Text(
              hasActiveWorkout
                  ? 'RESUME WORKOUT'
                  : selectedCard?.isCompleted == true
                  ? 'VIEW WORKOUT'
                  : 'START WORKOUT',
              style: AppTypography.labelBold.copyWith(letterSpacing: 1.2),
            ),
          ],
        ),
      ),
    );
  }
}
