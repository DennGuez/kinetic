import '../entities/workout_session.dart';

class WorkoutStats {
  final int totalWorkouts;
  final int completedThisWeek;
  final int currentStreak;
  final double weeklyProgress;
  final int weeklyTarget;

  const WorkoutStats({
    required this.totalWorkouts,
    required this.completedThisWeek,
    required this.currentStreak,
    required this.weeklyProgress,
    required this.weeklyTarget,
  });

  WorkoutStats copyWith({
    int? totalWorkouts,
    int? completedThisWeek,
    int? currentStreak,
    double? weeklyProgress,
    int? weeklyTarget,
  }) {
    return WorkoutStats(
      totalWorkouts: totalWorkouts ?? this.totalWorkouts,
      completedThisWeek: completedThisWeek ?? this.completedThisWeek,
      currentStreak: currentStreak ?? this.currentStreak,
      weeklyProgress: weeklyProgress ?? this.weeklyProgress,
      weeklyTarget: weeklyTarget ?? this.weeklyTarget,
    );
  }

  factory WorkoutStats.fromSessions(
    List<WorkoutSession> sessions, {
    int weeklyTarget = 5,
  }) {
    final now = DateTime.now();
    final weekRange = _currentWeekRange(now);
    final today = DateTime(now.year, now.month, now.day);

    final completedSessions = sessions
        .where((session) => session.completedAt != null)
        .toList()
      ..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));

    final completedThisWeek = completedSessions.where((session) {
      final completedAt = session.completedAt!;
      return _isWithinWeek(completedAt, weekRange);
    }).length;

    final streakDates = <DateTime>{};
    for (final session in completedSessions) {
      final completedAt = session.completedAt!;
      streakDates.add(
        DateTime(completedAt.year, completedAt.month, completedAt.day),
      );
    }

    var currentStreak = 0;
    var cursor = today;
    if (!streakDates.contains(today)) {
      cursor = today.subtract(const Duration(days: 1));
    }

    while (streakDates.contains(cursor)) {
      currentStreak += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final normalizedWeeklyTarget = weeklyTarget < 0 ? 0 : weeklyTarget;

    return WorkoutStats(
      totalWorkouts: completedSessions.length,
      completedThisWeek: completedThisWeek,
      currentStreak: currentStreak,
      weeklyProgress: normalizedWeeklyTarget == 0
          ? 0
          : (completedThisWeek / normalizedWeeklyTarget).clamp(0.0, 1.0),
      weeklyTarget: normalizedWeeklyTarget,
    );
  }
}

({DateTime start, DateTime endExclusive}) _currentWeekRange(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final monday = today.subtract(Duration(days: now.weekday - 1));
  final nextMonday = monday.add(const Duration(days: 7));
  return (start: monday, endExclusive: nextMonday);
}

bool _isWithinWeek(
  DateTime value,
  ({DateTime start, DateTime endExclusive}) weekRange,
) {
  return !value.isBefore(weekRange.start) &&
      value.isBefore(weekRange.endExclusive);
}
