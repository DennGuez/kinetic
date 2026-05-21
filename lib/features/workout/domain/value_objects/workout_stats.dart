import '../entities/workout_session.dart';

class WorkoutStats {
  final int totalWorkouts;
  final int completedThisWeek;
  final int currentStreak;
  final double weeklyProgress;

  const WorkoutStats({
    required this.totalWorkouts,
    required this.completedThisWeek,
    required this.currentStreak,
    required this.weeklyProgress,
  });

  factory WorkoutStats.fromSessions(List<WorkoutSession> sessions) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: now.weekday - 1));
    final sunday = monday.add(
      const Duration(days: 6, hours: 23, minutes: 59, seconds: 59),
    );

    final completedSessions = sessions
        .where((session) => session.completedAt != null)
        .toList()
      ..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));

    final completedThisWeek = completedSessions.where((session) {
      final completedAt = session.completedAt!;
      return completedAt.isAfter(monday) && completedAt.isBefore(sunday);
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

    const targetGoal = 5;

    return WorkoutStats(
      totalWorkouts: completedSessions.length,
      completedThisWeek: completedThisWeek,
      currentStreak: currentStreak,
      weeklyProgress: (completedThisWeek / targetGoal).clamp(0.0, 1.0),
    );
  }
}
