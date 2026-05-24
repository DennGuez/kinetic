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
            await ref.read(activeWorkoutProvider.notifier).startWorkout();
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
