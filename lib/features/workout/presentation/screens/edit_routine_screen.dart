import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/app_bottom_nav_bar.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';

class EditRoutineScreen extends StatefulWidget {
  const EditRoutineScreen({super.key});

  @override
  State<EditRoutineScreen> createState() => _EditRoutineScreenState();
}

class _EditRoutineScreenState extends State<EditRoutineScreen> {
  final TextEditingController _searchController = TextEditingController();

  final List<_RoutineDay> _days = [
    _RoutineDay(
      title: 'Day 1: Push',
      exercises: [
        _RoutineExercise(
          name: 'Barbell Bench Press',
          sets: 4,
          reps: '8-10',
          weightKg: 85,
          restSeconds: 90,
        ),
        _RoutineExercise(
          name: 'Incline Dumbbell Press',
          sets: 3,
          reps: '10-12',
          weightKg: 30,
          restSeconds: 75,
        ),
      ],
    ),
    _RoutineDay(
      title: 'Day 2: Pull',
      exercises: [
        _RoutineExercise(
          name: 'Deadlift',
          sets: 3,
          reps: '5',
          weightKg: 140,
          restSeconds: 120,
        ),
      ],
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _RoutineTopBar(
              onNotificationTap: () {},
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Routine',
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
                    _SearchBar(controller: _searchController),
                    const SizedBox(height: 24),
                    for (var dayIndex = 0; dayIndex < _days.length; dayIndex++) ...[
                      _RoutineDayCard(
                        day: _days[dayIndex],
                        onEditDay: () => _editDay(dayIndex),
                        onDeleteDay: () => _deleteDay(dayIndex),
                        onAddExercise: () => _addExercise(dayIndex),
                        onEditExercise: (exerciseIndex) {
                          _editExercise(dayIndex, exerciseIndex);
                        },
                        onRemoveExercise: (exerciseIndex) {
                          _removeExercise(dayIndex, exerciseIndex);
                        },
                        onOpenExercise: (exerciseIndex) {
                          context.push('/exercise-history');
                        },
                      ),
                      if (dayIndex < _days.length - 1) const SizedBox(height: 16),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: _addDay,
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
                ),
              ),
            ),
            const AppBottomNavBar(currentIndex: 2),
          ],
        ),
      ),
    );
  }

  Future<void> _addDay() async {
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

    setState(() {
      _days.add(_RoutineDay(title: value, exercises: []));
    });
  }

  Future<void> _editDay(int dayIndex) async {
    final controller = TextEditingController(text: _days[dayIndex].title);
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

    setState(() {
      _days[dayIndex] = _days[dayIndex].copyWith(title: value);
    });
  }

  void _deleteDay(int dayIndex) {
    setState(() {
      _days.removeAt(dayIndex);
    });
  }

  Future<void> _addExercise(int dayIndex) async {
    final exercise = await _showExerciseForm(title: 'Add exercise');
    if (exercise == null) {
      return;
    }

    setState(() {
      _days[dayIndex].exercises.add(exercise);
    });
  }

  Future<void> _editExercise(int dayIndex, int exerciseIndex) async {
    final exercise = await _showExerciseForm(
      title: 'Edit exercise',
      initial: _days[dayIndex].exercises[exerciseIndex],
    );
    if (exercise == null) {
      return;
    }

    setState(() {
      _days[dayIndex].exercises[exerciseIndex] = exercise;
    });
  }

  void _removeExercise(int dayIndex, int exerciseIndex) {
    setState(() {
      _days[dayIndex].exercises.removeAt(exerciseIndex);
    });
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

  Future<_RoutineExercise?> _showExerciseForm({
    required String title,
    _RoutineExercise? initial,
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

    return _RoutineExercise(
      name: name,
      sets: sets,
      reps: reps,
      weightKg: weightKg,
      restSeconds: restSeconds,
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    String? hint,
  }) {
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
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primaryFixed, width: 1.5),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }

  ButtonStyle _primaryButtonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: AppColors.primaryFixed,
      foregroundColor: AppColors.onPrimaryFixed,
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      elevation: 0,
    );
  }

  ButtonStyle _secondaryButtonStyle() {
    return OutlinedButton.styleFrom(
      foregroundColor: AppColors.onSurface,
      minimumSize: const Size.fromHeight(52),
      side: const BorderSide(color: AppColors.outlineVariant),
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}

class _RoutineTopBar extends StatelessWidget {
  final VoidCallback onNotificationTap;

  const _RoutineTopBar({
    required this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Color(0xFF080808),
        border: Border(
          bottom: BorderSide(color: Colors.white10),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(Icons.fitness_center, color: Color(0xFFCCFF00)),
              const SizedBox(width: 12),
              Text(
                'KINETIC',
                style: AppTypography.headlineMd.copyWith(
                  color: const Color(0xFFCCFF00),
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          IconButton(
            onPressed: onNotificationTap,
            icon: const Icon(Icons.notifications, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;

  const _SearchBar({
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: TextField(
        controller: controller,
        style: AppTypography.bodyLg.copyWith(color: AppColors.onSurface),
        decoration: InputDecoration(
          hintText: 'Search exercises to add...',
          hintStyle: AppTypography.bodyLg.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
          prefixIcon: const Icon(Icons.search, color: AppColors.onSurfaceVariant),
          filled: true,
          fillColor: AppColors.surfaceContainerHighest,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(color: AppColors.outlineVariant),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(color: AppColors.primaryFixed),
          ),
        ),
      ),
    );
  }
}

class _RoutineDayCard extends StatelessWidget {
  final _RoutineDay day;
  final VoidCallback onEditDay;
  final VoidCallback onDeleteDay;
  final VoidCallback onAddExercise;
  final void Function(int exerciseIndex) onEditExercise;
  final void Function(int exerciseIndex) onRemoveExercise;
  final void Function(int exerciseIndex) onOpenExercise;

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
                    const Icon(Icons.drag_indicator, color: AppColors.onSurfaceVariant),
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
                  icon: const Icon(Icons.more_vert, color: AppColors.onSurfaceVariant),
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
                  onTap: () => onOpenExercise(i),
                  onEdit: () => onEditExercise(i),
                  onRemove: () => onRemoveExercise(i),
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
              icon: const Icon(Icons.add, color: AppColors.onSurfaceVariant, size: 18),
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
  final _RoutineExercise exercise;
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
                  const Icon(Icons.drag_indicator, color: AppColors.onSurfaceVariant),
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

class _RoutineDay {
  final String title;
  final List<_RoutineExercise> exercises;

  _RoutineDay({
    required this.title,
    required this.exercises,
  });

  _RoutineDay copyWith({
    String? title,
    List<_RoutineExercise>? exercises,
  }) {
    return _RoutineDay(
      title: title ?? this.title,
      exercises: exercises ?? this.exercises,
    );
  }
}

class _RoutineExercise {
  final String name;
  final int sets;
  final String reps;
  final double weightKg;
  final int restSeconds;

  _RoutineExercise({
    required this.name,
    required this.sets,
    required this.reps,
    required this.weightKg,
    required this.restSeconds,
  });

  String get summary =>
      '$sets sets x $reps reps · ${weightKg.toStringAsFixed(weightKg.truncateToDouble() == weightKg ? 0 : 1)}kg · ${restSeconds}s rest';
}
