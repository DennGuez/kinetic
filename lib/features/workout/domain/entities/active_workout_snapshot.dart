import 'session_exercise.dart';
import 'workout_session.dart';
import 'workout_set.dart';

class ActiveWorkoutSnapshot {
  final WorkoutSession session;
  final List<SessionExercise> exercises;
  final Map<String, List<WorkoutSet>> sets;

  const ActiveWorkoutSnapshot({
    required this.session,
    required this.exercises,
    required this.sets,
  });
}
