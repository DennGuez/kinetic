import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/app_tab_screen_shell.dart';
import '../../../../core/providers/session_provider.dart';
import '../../../../core/providers/sync_provider.dart';
import '../../../routines/domain/entities/user_routine.dart';
import '../../../routines/presentation/providers/routine_providers.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';

class EditRoutineScreen extends ConsumerStatefulWidget {
  const EditRoutineScreen({super.key});

  @override
  ConsumerState<EditRoutineScreen> createState() => _EditRoutineScreenState();
}

class _EditRoutineScreenState extends ConsumerState<EditRoutineScreen> {
  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final routineAsync = ref.watch(activeRoutineProvider);

    return AppTabScreenShell(
      currentIndex: 2,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: user == null
          ? const SizedBox.shrink()
          : routineAsync.when(
              data: (routine) {
                if (routine == null) {
                  return const SizedBox.shrink();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      routine.title,
                      style: AppTypography.displayLg.copyWith(
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Customize your elite training schedule.',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    for (final day in routine.days) ...[
                      _RoutineDayCard(
                        day: day,
                        onEditDay: () => _editDay(day),
                        onDeleteDay: () => _deleteDay(day),
                        onAddExercise: () => _addExercise(day),
                        onEditExercise: (exercise) {
                          _editExercise(exercise);
                        },
                        onRemoveExercise: (exercise) {
                          _removeExercise(exercise);
                        },
                        onOpenExercise: (_) {
                          context.push('/exercise-history');
                        },
                      ),
                      if (day != routine.days.last) const SizedBox(height: 16),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: () => _addDay(user.id),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryFixed,
                          foregroundColor: AppColors.onPrimaryFixed,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 4,
                        ),
                        icon: const Icon(Icons.add_circle_outline),
                        label: Text(
                          'ADD NEW DAY',
                          style: AppTypography.labelBold.copyWith(
                            color: AppColors.onPrimaryFixed,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (error, stackTrace) => Text(
                'Error loading routine: $error',
                style: AppTypography.bodySm.copyWith(color: AppColors.error),
              ),
            ),
    );
  }

  Future<void> _addDay(String userId) async {
    final controller = TextEditingController();
    final saved = await _showTextDialog(
      title: 'Add day',
      label: 'Day title',
      controller: controller,
    );
    if (!saved) {
      return;
    }

    final value = controller.text.trim();
    if (value.isEmpty) {
      return;
    }

    await ref.read(routineRepositoryProvider).addDay(userId, value);
    await ref.read(syncServiceProvider).syncNow();
  }

  Future<void> _editDay(RoutineDayDraft day) async {
    final controller = TextEditingController(text: day.title);
    final saved = await _showTextDialog(
      title: 'Edit day',
      label: 'Day title',
      controller: controller,
    );
    if (!saved) {
      return;
    }

    final value = controller.text.trim();
    if (value.isEmpty) {
      return;
    }

    await ref.read(routineRepositoryProvider).renameDay(day.id, value);
    await ref.read(syncServiceProvider).syncNow();
  }

  Future<void> _deleteDay(RoutineDayDraft day) async {
    await ref.read(routineRepositoryProvider).deleteDay(day.id);
    await ref.read(syncServiceProvider).syncNow();
  }

  Future<void> _addExercise(RoutineDayDraft day) async {
    final exercise = await _showExerciseForm(title: 'Add exercise');
    if (exercise == null) {
      return;
    }

    await ref.read(routineRepositoryProvider).addExercise(day.id, exercise);
    await ref.read(syncServiceProvider).syncNow();
  }

  Future<void> _editExercise(RoutineExerciseDraft exercise) async {
    final updated = await _showExerciseForm(
      title: 'Edit exercise',
      initial: exercise,
    );
    if (updated == null) {
      return;
    }

    await ref
        .read(routineRepositoryProvider)
        .updateExercise(exercise.id, updated);
    await ref.read(syncServiceProvider).syncNow();
  }

  Future<void> _removeExercise(RoutineExerciseDraft exercise) async {
    await ref.read(routineRepositoryProvider).deleteExercise(exercise.id);
    await ref.read(syncServiceProvider).syncNow();
  }

  Future<bool> _showTextDialog({
    required String title,
    required String label,
    required TextEditingController controller,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.outlineVariant),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x66000000),
                      blurRadius: 32,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.headlineMd.copyWith(
                        color: AppColors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Keep your routine structure clean and consistent.',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: controller,
                      style: AppTypography.bodyLg.copyWith(
                        color: AppColors.onBackground,
                      ),
                      decoration: _fieldDecoration(label: label),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            style: _secondaryButtonStyle(),
                            child: Text(
                              'Cancel',
                              style: AppTypography.labelBold.copyWith(
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(context).pop(true),
                            style: _primaryButtonStyle(),
                            child: Text(
                              'Save',
                              style: AppTypography.labelBold.copyWith(
                                color: AppColors.onPrimaryFixed,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ) ??
        false;
  }

  Future<RoutineExerciseInput?> _showExerciseForm({
    required String title,
    RoutineExerciseDraft? initial,
  }) async {
    final nameController = TextEditingController(text: initial?.name ?? '');
    final setsController = TextEditingController(
      text: initial != null ? '${initial.sets}' : '',
    );
    final repsController = TextEditingController(text: initial?.reps ?? '');
    final weightController = TextEditingController(
      text: initial != null ? '${initial.weightKg}' : '',
    );
    final restController = TextEditingController(
      text: initial != null ? '${initial.restSeconds}' : '',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 520),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.outlineVariant),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 32,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.headlineMd.copyWith(
                      color: AppColors.onBackground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Dial in the exact prescription for this movement.',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Exercise',
                    style: AppTypography.labelBold.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: nameController,
                    style: AppTypography.bodyLg.copyWith(
                      color: AppColors.onBackground,
                    ),
                    decoration: _fieldDecoration(
                      label: 'Exercise name',
                      hint: 'Barbell Bench Press',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Prescription',
                    style: AppTypography.labelBold.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: setsController,
                          keyboardType: TextInputType.number,
                          style: AppTypography.bodyLg.copyWith(
                            color: AppColors.onBackground,
                          ),
                          decoration: _fieldDecoration(
                            label: 'Sets',
                            hint: '4',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: repsController,
                          style: AppTypography.bodyLg.copyWith(
                            color: AppColors.onBackground,
                          ),
                          decoration: _fieldDecoration(
                            label: 'Reps',
                            hint: '8-10',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: weightController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: AppTypography.bodyLg.copyWith(
                            color: AppColors.onBackground,
                          ),
                          decoration: _fieldDecoration(
                            label: 'Weight (kg)',
                            hint: '85',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: restController,
                          keyboardType: TextInputType.number,
                          style: AppTypography.bodyLg.copyWith(
                            color: AppColors.onBackground,
                          ),
                          decoration: _fieldDecoration(
                            label: 'Rest (sec)',
                            hint: '90',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          style: _secondaryButtonStyle(),
                          child: Text(
                            'Cancel',
                            style: AppTypography.labelBold.copyWith(
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          style: _primaryButtonStyle(),
                          child: Text(
                            'Save',
                            style: AppTypography.labelBold.copyWith(
                              color: AppColors.onPrimaryFixed,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (saved != true) {
      return null;
    }

    final name = nameController.text.trim();
    final sets = int.tryParse(setsController.text.trim());
    final reps = repsController.text.trim();
    final weightKg = double.tryParse(weightController.text.trim());
    final restSeconds = int.tryParse(restController.text.trim());

    if (name.isEmpty ||
        sets == null ||
        reps.isEmpty ||
        weightKg == null ||
        restSeconds == null) {
      return null;
    }

    return RoutineExerciseInput(
      name: name,
      sets: sets,
      reps: reps,
      weightKg: weightKg,
      restSeconds: restSeconds,
    );
  }

  InputDecoration _fieldDecoration({required String label, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: AppTypography.bodySm.copyWith(
        color: AppColors.onSurfaceVariant,
      ),
      hintStyle: AppTypography.bodySm.copyWith(
        color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
      ),
      filled: true,
      fillColor: AppColors.surfaceContainerHigh,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primaryFixed, width: 1.5),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  ButtonStyle _primaryButtonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: AppColors.primaryFixed,
      foregroundColor: AppColors.onPrimaryFixed,
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
    );
  }

  ButtonStyle _secondaryButtonStyle() {
    return OutlinedButton.styleFrom(
      foregroundColor: AppColors.onSurface,
      minimumSize: const Size.fromHeight(52),
      side: const BorderSide(color: AppColors.outlineVariant),
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

class _RoutineDayCard extends StatelessWidget {
  final RoutineDayDraft day;
  final VoidCallback onEditDay;
  final VoidCallback onDeleteDay;
  final VoidCallback onAddExercise;
  final void Function(RoutineExerciseDraft exercise) onEditExercise;
  final void Function(RoutineExerciseDraft exercise) onRemoveExercise;
  final void Function(RoutineExerciseDraft exercise) onOpenExercise;

  const _RoutineDayCard({
    required this.day,
    required this.onEditDay,
    required this.onDeleteDay,
    required this.onAddExercise,
    required this.onEditExercise,
    required this.onRemoveExercise,
    required this.onOpenExercise,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: AppColors.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.drag_indicator,
                      color: AppColors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      day.title,
                      style: AppTypography.headlineMd.copyWith(
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
                PopupMenuButton<String>(
                  color: AppColors.surfaceContainerHigh,
                  icon: const Icon(
                    Icons.more_vert,
                    color: AppColors.onSurfaceVariant,
                  ),
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEditDay();
                    } else if (value == 'delete') {
                      onDeleteDay();
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem<String>(
                      value: 'edit',
                      child: Text('Edit day'),
                    ),
                    PopupMenuItem<String>(
                      value: 'delete',
                      child: Text('Delete day'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Column(
            children: [
              for (var i = 0; i < day.exercises.length; i++) ...[
                _RoutineExerciseTile(
                  exercise: day.exercises[i],
                  onTap: () => onOpenExercise(day.exercises[i]),
                  onEdit: () => onEditExercise(day.exercises[i]),
                  onRemove: () => onRemoveExercise(day.exercises[i]),
                ),
                if (i < day.exercises.length - 1) const SizedBox(height: 4),
              ],
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: onAddExercise,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.outlineVariant),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(
                Icons.add,
                color: AppColors.onSurfaceVariant,
                size: 18,
              ),
              label: Text(
                'ADD EXERCISE',
                style: AppTypography.labelBold.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutineExerciseTile extends StatelessWidget {
  final RoutineExerciseDraft exercise;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  const _RoutineExerciseTile({
    required this.exercise,
    required this.onTap,
    required this.onEdit,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.transparent),
        ),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  const Icon(
                    Icons.drag_indicator,
                    color: AppColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          exercise.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelBold.copyWith(
                            color: AppColors.onSurface,
                          ),
                        ),
                        Text(
                          exercise.summary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onEdit,
                  icon: const Icon(
                    Icons.edit,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onRemove,
                  icon: Icon(
                    Icons.do_not_disturb_on,
                    color: AppColors.error.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
