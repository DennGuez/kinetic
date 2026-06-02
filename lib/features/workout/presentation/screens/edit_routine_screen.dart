import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/app_tab_screen_shell.dart';
import '../../../../core/providers/notifications_provider.dart';
import '../../../../core/providers/session_provider.dart';
import '../../../../core/providers/sync_provider.dart';
import '../../../routines/domain/entities/user_routine.dart';
import '../../../routines/domain/routine_weekdays.dart';
import '../../../routines/presentation/providers/routine_providers.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/exercise_catalog.dart';
import '../providers/workout_providers.dart';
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
                  return _EmptyRoutineState(
                    onCreateFirstDay: () => _addDay(user.id),
                  );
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
                          _editExercise(day, exercise);
                        },
                        onRemoveExercise: (exercise) {
                          _removeExercise(day, exercise);
                        },
                        onOpenExercise: (exercise) {
                          context.push(
                            '/exercise-history?exerciseId=${Uri.encodeComponent(exercise.exerciseId)}&exerciseName=${Uri.encodeComponent(exercise.name)}',
                          );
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
    final availableWeekdays = await ref
        .read(routineRepositoryProvider)
        .getAvailableWeekdayKeys(userId);
    if (availableWeekdays.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All weekdays are already in use for this routine.'),
          ),
        );
      }
      return;
    }

    final selection = await _showAddDayDialog(availableWeekdays);
    if (selection == null) {
      return;
    }

    await ref
        .read(routineRepositoryProvider)
        .addDay(userId, selection.weekdayKey, selection.title);
    await ref.read(syncServiceProvider).syncNow();
    final routine = await ref.read(activeRoutineProvider.future);
    await ref.read(reminderSchedulerProvider).syncRoutineReminders(routine);
    await ref.read(reminderSchedulerProvider).syncInboxFromRoutine(routine);
  }

  Future<void> _editDay(RoutineDayDraft day) async {
    final updated = await _showEditDayDialog(day);
    if (updated == null) {
      return;
    }
    await ref
        .read(routineRepositoryProvider)
        .renameDay(day.id, updated.title.trim());
    await ref
        .read(routineRepositoryProvider)
        .updateDayReminder(
          dayId: day.id,
          reminderEnabled: updated.reminderEnabled,
          reminderHour: updated.reminderHour,
          reminderMinute: updated.reminderMinute,
        );
    await ref.read(syncServiceProvider).syncNow();
    final routine = await ref.read(activeRoutineProvider.future);
    await ref.read(reminderSchedulerProvider).syncRoutineReminders(routine);
    await ref.read(reminderSchedulerProvider).syncInboxFromRoutine(routine);
  }

  Future<void> _deleteDay(RoutineDayDraft day) async {
    await ref.read(reminderSchedulerProvider).cancelReminderForDay(day.id);
    await ref.read(routineRepositoryProvider).deleteDay(day.id);
    await ref.read(syncServiceProvider).syncNow();
  }

  Future<void> _addExercise(RoutineDayDraft day) async {
    var catalog = await ref.read(workoutRepositoryProvider).getExercises();
    catalog = _dedupeExercises(catalog);

    final exercise = await _showLibraryExerciseForm(catalog: catalog);
    if (exercise == null) {
      return;
    }

    await ref.read(routineRepositoryProvider).addExercise(day.id, exercise);
    await ref
        .read(workoutRepositoryProvider)
        .syncRoutineDayToActiveSession(day.id);
    await ref.read(syncServiceProvider).syncNow();
  }

  Future<void> _editExercise(
    RoutineDayDraft day,
    RoutineExerciseDraft exercise,
  ) async {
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
    await ref
        .read(workoutRepositoryProvider)
        .syncRoutineDayToActiveSession(day.id);
    await ref.read(syncServiceProvider).syncNow();
  }

  Future<void> _removeExercise(
    RoutineDayDraft day,
    RoutineExerciseDraft exercise,
  ) async {
    await ref.read(routineRepositoryProvider).deleteExercise(exercise.id);
    await ref
        .read(workoutRepositoryProvider)
        .syncRoutineDayToActiveSession(day.id);
    await ref.read(syncServiceProvider).syncNow();
  }

  Future<_EditRoutineDayResult?> _showEditDayDialog(RoutineDayDraft day) async {
    final controller = TextEditingController(text: day.title);
    var reminderEnabled = day.reminderEnabled;
    TimeOfDay? reminderTime =
        day.reminderHour != null && day.reminderMinute != null
        ? TimeOfDay(hour: day.reminderHour!, minute: day.reminderMinute!)
        : const TimeOfDay(hour: 18, minute: 0);

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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
                      'Edit workout day',
                      style: AppTypography.headlineMd.copyWith(
                        color: AppColors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rename this workout and decide if you want a weekly reminder.',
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
                      decoration: _fieldDecoration(
                        label: 'Workout name',
                        hint: 'Push',
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.outlineVariant),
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
                                      'Reminder',
                                      style: AppTypography.labelBold.copyWith(
                                        color: AppColors.onBackground,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      reminderEnabled
                                          ? '${day.weekdayLabel} · ${_formatReminderTime(reminderTime!)}'
                                          : 'Off',
                                      style: AppTypography.bodySm.copyWith(
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: reminderEnabled,
                                onChanged: (value) => setModalState(() {
                                  reminderEnabled = value;
                                }),
                                activeThumbColor: AppColors.primary,
                                activeTrackColor: AppColors.surfaceTint,
                              ),
                            ],
                          ),
                          if (reminderEnabled) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final next = await showTimePicker(
                                  context: context,
                                  initialTime: reminderTime!,
                                  builder: (context, child) => Theme(
                                    data: Theme.of(context).copyWith(
                                      colorScheme: Theme.of(context).colorScheme
                                          .copyWith(
                                            primary: AppColors.primaryFixed,
                                          ),
                                    ),
                                    child: child!,
                                  ),
                                );
                                if (next == null) {
                                  return;
                                }
                                setModalState(() {
                                  reminderTime = next;
                                });
                              },
                              icon: const Icon(Icons.schedule),
                              label: Text(
                                'Set time · ${_formatReminderTime(reminderTime!)}',
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primaryFixed,
                                side: BorderSide(
                                  color: AppColors.primaryFixed.withValues(
                                    alpha: 0.25,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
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
        );
      },
    );

    if (saved != true) {
      return null;
    }

    final title = controller.text.trim();
    if (title.isEmpty) {
      return null;
    }

    return _EditRoutineDayResult(
      title: title,
      reminderEnabled: reminderEnabled,
      reminderHour: reminderEnabled ? reminderTime?.hour : null,
      reminderMinute: reminderEnabled ? reminderTime?.minute : null,
    );
  }

  Future<_NewRoutineDaySelection?> _showAddDayDialog(
    List<String> availableWeekdays,
  ) async {
    final controller = TextEditingController();
    var selectedWeekday = availableWeekdays.first;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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
                      'Add routine day',
                      style: AppTypography.headlineMd.copyWith(
                        color: AppColors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose an available weekday and name the workout for that day.',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<String>(
                      initialValue: selectedWeekday,
                      dropdownColor: AppColors.surfaceContainerHigh,
                      style: AppTypography.bodyLg.copyWith(
                        color: AppColors.onBackground,
                      ),
                      decoration: _fieldDecoration(label: 'Weekday'),
                      items: [
                        for (final weekdayKey in availableWeekdays)
                          DropdownMenuItem<String>(
                            value: weekdayKey,
                            child: Text(routineWeekdayLabel(weekdayKey)),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null) {
                          return;
                        }
                        setModalState(() {
                          selectedWeekday = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: controller,
                      style: AppTypography.bodyLg.copyWith(
                        color: AppColors.onBackground,
                      ),
                      decoration: _fieldDecoration(
                        label: 'Workout name',
                        hint: 'Push',
                      ),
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
        );
      },
    );

    final title = controller.text.trim();
    if (saved != true || title.isEmpty) {
      return null;
    }

    return _NewRoutineDaySelection(weekdayKey: selectedWeekday, title: title);
  }

  Future<RoutineExerciseInput?> _showExerciseForm({
    required String title,
    RoutineExerciseDraft? initial,
  }) async {
    final setsController = TextEditingController(
      text: initial != null ? '${initial.sets}' : '',
    );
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
                    initial?.name ?? title,
                    style: AppTypography.headlineMd.copyWith(
                      color: AppColors.onBackground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Adjust the prescription for this movement.',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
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

    final sets = int.tryParse(setsController.text.trim());
    final weightKg = double.tryParse(weightController.text.trim());
    final restSeconds = int.tryParse(restController.text.trim());

    if (sets == null || weightKg == null || restSeconds == null) {
      return null;
    }

    return RoutineExerciseInput(
      exerciseId: initial?.exerciseId,
      name: initial?.name ?? '',
      sets: sets,
      weightKg: weightKg,
      restSeconds: restSeconds,
    );
  }

  Future<RoutineExerciseInput?> _showLibraryExerciseForm({
    required List<Exercise> catalog,
  }) async {
    final user = ref.read(currentUserProvider);
    final setsController = TextEditingController();
    final weightController = TextEditingController();
    final restController = TextEditingController();
    final categories = systemExerciseCategories;
    var library = List<Exercise>.from(catalog);
    var selectedCategory = categories.first;
    Exercise? selectedExercise = catalog.isNotEmpty ? catalog.first : null;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filteredCatalog = library
                .where((exercise) => exercise.category == selectedCategory)
                .toList();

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
                        'Add exercise',
                        style: AppTypography.headlineMd.copyWith(
                          color: AppColors.onBackground,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Choose a movement from your library and set the plan for this session template.',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Exercise library',
                        style: AppTypography.labelBold.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final category in categories)
                            _ExerciseCategoryChip(
                              label: category,
                              isSelected: selectedCategory == category,
                              onTap: () => setModalState(() {
                                selectedCategory = category;
                                final visible = library
                                    .where(
                                      (exercise) =>
                                          exercise.category == category,
                                    )
                                    .toList();
                                selectedExercise = visible.isEmpty
                                    ? null
                                    : visible.first;
                              }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: user == null
                              ? null
                              : () async {
                                  final name = await _showCreateExerciseDialog(
                                    selectedCategory,
                                  );
                                  if (name == null || !mounted) {
                                    return;
                                  }

                                  final created = await ref
                                      .read(routineRepositoryProvider)
                                      .createExercise(
                                        userId: user.id,
                                        name: name,
                                        category: selectedCategory,
                                      );
                                  await ref.read(syncServiceProvider).syncNow();

                                  setModalState(() {
                                    library = _dedupeExercises([
                                      ...library,
                                      created,
                                    ]);
                                    selectedExercise = created;
                                  });
                                },
                          icon: const Icon(Icons.add_circle_outline, size: 18),
                          label: Text(
                            'Create in $selectedCategory',
                            style: AppTypography.labelBold.copyWith(
                              color: AppColors.primaryFixed,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 260),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: filteredCatalog.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Text(
                                    'No exercises in $selectedCategory yet. Create one to keep building your library.',
                                    style: AppTypography.bodySm.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                itemCount: filteredCatalog.length,
                                separatorBuilder: (_, _) => Divider(
                                  height: 1,
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                                itemBuilder: (context, index) {
                                  final exercise = filteredCatalog[index];
                                  final isSelected =
                                      selectedExercise?.id == exercise.id;
                                  return _ExerciseLibraryTile(
                                    exercise: exercise,
                                    isSelected: isSelected,
                                    onTap: () => setModalState(() {
                                      selectedExercise = exercise;
                                    }),
                                  );
                                },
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
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: weightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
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
                                'Add',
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
      },
    );

    if (saved != true || selectedExercise == null) {
      return null;
    }

    final exercise = selectedExercise!;

    final sets = int.tryParse(setsController.text.trim());
    final weightKg = double.tryParse(weightController.text.trim());
    final restSeconds = int.tryParse(restController.text.trim());

    if (sets == null || weightKg == null || restSeconds == null) {
      return null;
    }

    return RoutineExerciseInput(
      exerciseId: exercise.id,
      name: exercise.name,
      sets: sets,
      weightKg: weightKg,
      restSeconds: restSeconds,
    );
  }

  Future<String?> _showCreateExerciseDialog(String category) async {
    final controller = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create $category exercise',
                  style: AppTypography.headlineMd.copyWith(
                    color: AppColors.onBackground,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'This exercise will be saved in $category and added to your personal library.',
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
                  decoration: _fieldDecoration(
                    label: 'Exercise name',
                    hint: 'Chest Supported Row',
                  ),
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
                          'Create',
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
    );

    if (saved != true) {
      return null;
    }

    final value = controller.text.trim();
    if (value.isEmpty) {
      return null;
    }

    return value;
  }

  List<Exercise> _dedupeExercises(List<Exercise> exercises) {
    final unique = <String, Exercise>{};
    for (final exercise in exercises) {
      final category = normalizeExerciseCategory(exercise.category);
      final key = '${category.toLowerCase()}::${exercise.name.toLowerCase()}';
      unique.putIfAbsent(
        key,
        () => Exercise(
          id: exercise.id,
          name: exercise.name,
          category: category,
          description: exercise.description,
          createdBy: exercise.createdBy,
          createdAt: exercise.createdAt,
        ),
      );
    }

    final values = unique.values.toList()
      ..sort((a, b) {
        final categoryCompare = systemExerciseCategories
            .indexOf(a.category)
            .compareTo(systemExerciseCategories.indexOf(b.category));
        if (categoryCompare != 0) {
          return categoryCompare;
        }
        return a.name.compareTo(b.name);
      });
    return values;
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

class _EmptyRoutineState extends StatelessWidget {
  const _EmptyRoutineState({required this.onCreateFirstDay});

  final VoidCallback onCreateFirstDay;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.calendar_today_outlined,
              color: AppColors.primaryFixed,
              size: 32,
            ),
            const SizedBox(height: 16),
            Text(
              'Create your routine',
              style: AppTypography.headlineMd.copyWith(
                color: AppColors.onBackground,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add your first workout day to start building your weekly plan.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: onCreateFirstDay,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryFixed,
                  foregroundColor: AppColors.onPrimaryFixed,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add_circle_outline),
                label: Text(
                  'ADD FIRST DAY',
                  style: AppTypography.labelBold.copyWith(
                    color: AppColors.onPrimaryFixed,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseCategoryChip extends StatelessWidget {
  const _ExerciseCategoryChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryFixed.withValues(alpha: 0.18)
              : AppColors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryFixed
                : AppColors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelBold.copyWith(
            color: isSelected
                ? AppColors.primaryFixed
                : AppColors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _ExerciseLibraryTile extends StatelessWidget {
  const _ExerciseLibraryTile({
    required this.exercise,
    required this.isSelected,
    required this.onTap,
  });

  final Exercise exercise;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryFixed.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    style: AppTypography.bodyLg.copyWith(
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    exercise.category,
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppColors.primaryFixed : Colors.transparent,
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryFixed
                      : AppColors.outlineVariant,
                ),
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      size: 14,
                      color: AppColors.onPrimaryFixed,
                    )
                  : null,
            ),
          ],
        ),
      ),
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          day.weekdayLabel,
                          style: AppTypography.labelBold.copyWith(
                            color: AppColors.surfaceTint,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          day.title,
                          style: AppTypography.headlineMd.copyWith(
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Reminder · ${day.reminderSummary}',
                          style: AppTypography.bodySm.copyWith(
                            color: day.reminderEnabled
                                ? AppColors.primaryFixed
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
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
                      child: Text('Edit workout & reminder'),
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
              icon: const Icon(Icons.add, color: AppColors.primaryFixed),
              label: Text(
                'Add exercise',
                style: AppTypography.labelBold.copyWith(
                  color: AppColors.primaryFixed,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: AppColors.primaryFixed.withValues(alpha: 0.25),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewRoutineDaySelection {
  const _NewRoutineDaySelection({
    required this.weekdayKey,
    required this.title,
  });

  final String weekdayKey;
  final String title;
}

class _EditRoutineDayResult {
  const _EditRoutineDayResult({
    required this.title,
    required this.reminderEnabled,
    required this.reminderHour,
    required this.reminderMinute,
  });

  final String title;
  final bool reminderEnabled;
  final int? reminderHour;
  final int? reminderMinute;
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

String _formatReminderTime(TimeOfDay time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
