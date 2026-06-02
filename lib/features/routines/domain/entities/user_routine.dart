class RoutineExerciseDraft {
  final String id;
  final String exerciseId;
  final String name;
  final int sets;
  final double weightKg;
  final int restSeconds;

  const RoutineExerciseDraft({
    required this.id,
    required this.exerciseId,
    required this.name,
    required this.sets,
    required this.weightKg,
    required this.restSeconds,
  });

  String get summary => '$sets sets · ${weightKg}kg · ${restSeconds}s rest';
}

class RoutineDayDraft {
  final String id;
  final String weekdayKey;
  final String weekdayLabel;
  final String title;
  final bool reminderEnabled;
  final int? reminderHour;
  final int? reminderMinute;
  final List<RoutineExerciseDraft> exercises;

  const RoutineDayDraft({
    required this.id,
    required this.weekdayKey,
    required this.weekdayLabel,
    required this.title,
    required this.reminderEnabled,
    required this.reminderHour,
    required this.reminderMinute,
    required this.exercises,
  });

  String get reminderSummary {
    if (!reminderEnabled || reminderHour == null || reminderMinute == null) {
      return 'Off';
    }

    final hour = reminderHour!.toString().padLeft(2, '0');
    final minute = reminderMinute!.toString().padLeft(2, '0');
    return '$weekdayLabel · $hour:$minute';
  }
}

class UserRoutine {
  final String id;
  final String title;
  final List<RoutineDayDraft> days;

  const UserRoutine({
    required this.id,
    required this.title,
    required this.days,
  });
}

class RoutineExerciseInput {
  final String? exerciseId;
  final String name;
  final int sets;
  final double weightKg;
  final int restSeconds;

  const RoutineExerciseInput({
    this.exerciseId,
    required this.name,
    required this.sets,
    required this.weightKg,
    required this.restSeconds,
  });
}
