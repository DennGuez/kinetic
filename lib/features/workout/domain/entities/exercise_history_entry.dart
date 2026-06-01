import 'workout_set.dart';

class ExerciseHistoryEntry {
  final String sessionId;
  final String sessionName;
  final String exerciseId;
  final String exerciseName;
  final DateTime completedAt;
  final List<WorkoutSet> sets;
  final WorkoutSet? bestSet;
  final double totalVolume;

  const ExerciseHistoryEntry({
    required this.sessionId,
    required this.sessionName,
    required this.exerciseId,
    required this.exerciseName,
    required this.completedAt,
    required this.sets,
    required this.bestSet,
    required this.totalVolume,
  });

  int get setCount => sets.length;
}
