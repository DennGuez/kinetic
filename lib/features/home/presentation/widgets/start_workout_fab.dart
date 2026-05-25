import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../../routines/domain/entities/user_routine.dart';
import '../../../routines/domain/routine_weekdays.dart';
import '../../../routines/presentation/providers/routine_providers.dart';
import '../../../workout/presentation/providers/workout_providers.dart';

class StartWorkoutFab extends ConsumerWidget {
  const StartWorkoutFab({
    super.key,
    this.margin,
    this.fullWidth = false,
  });

  final EdgeInsetsGeometry? margin;
  final bool fullWidth;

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
            final routine = await ref.read(activeRoutineProvider.future);
            if (routine == null || routine.days.isEmpty) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Create at least one routine day before starting a workout.',
                    ),
                  ),
                );
              }
              return;
            }

            final todayKey = routineWeekdayKeyForDate(DateTime.now());
            RoutineDayDraft? selectedDay;
            for (final day in routine.days) {
              if (day.weekdayKey == todayKey) {
                selectedDay = day;
                break;
              }
            }

            if (!context.mounted) {
              return;
            }
            selectedDay ??= await _showRoutineDaySelector(context, routine.days);
            if (selectedDay == null) {
              return;
            }

            await ref
                .read(activeWorkoutProvider.notifier)
                .startWorkoutFromRoutineDay(selectedDay.id);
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
            Icon(hasActiveWorkout ? Icons.play_circle_fill : Icons.play_arrow),
            const SizedBox(width: 8),
            Text(
              hasActiveWorkout ? 'RESUME WORKOUT' : 'START WORKOUT',
              style: AppTypography.labelBold.copyWith(letterSpacing: 1.2),
            ),
          ],
        ),
      ),
    );
  }
}

Future<RoutineDayDraft?> _showRoutineDaySelector(
  BuildContext context,
  List<RoutineDayDraft> days,
) {
  return showModalBottomSheet<RoutineDayDraft>(
    context: context,
    backgroundColor: AppColors.surfaceContainer,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (context) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Choose workout day',
                style: AppTypography.headlineMd.copyWith(
                  color: AppColors.onBackground,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'No workout is scheduled for today. Pick one of your routine days.',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              for (final day in days) ...[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 0),
                  title: Text(
                    day.title,
                    style: AppTypography.headlineMd.copyWith(
                      fontSize: 20,
                      height: 24 / 20,
                      color: AppColors.onBackground,
                    ),
                  ),
                  subtitle: Text(
                    day.weekdayLabel,
                    style: AppTypography.labelBold.copyWith(
                      color: AppColors.surfaceTint,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.onSurfaceVariant,
                  ),
                  onTap: () => Navigator.of(context).pop(day),
                ),
                if (day != days.last)
                  Divider(
                    color: AppColors.outlineVariant.withValues(alpha: 0.4),
                    height: 1,
                  ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
