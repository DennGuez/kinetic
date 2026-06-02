import '../entities/active_workout_snapshot.dart';
import '../entities/exercise.dart';
import '../entities/session_exercise.dart';
import '../entities/workout_session.dart';
import '../entities/workout_set.dart';

abstract class WorkoutRepository {
  Future<List<Exercise>> getExercises();

  Future<List<WorkoutSession>> getWorkoutSessions();

  Future<WorkoutSession> startSession({required String name});

  Future<ActiveWorkoutSnapshot> startSessionFromRoutineDay({
    required String routineDayId,
  });

  Future<void> pauseSessionTimer(String sessionId);

  Future<void> resumeSessionTimer(String sessionId);

  Future<WorkoutSession> completeSession(String sessionId, {String? notes});

  Future<void> deleteSession(String sessionId);

  Future<SessionExercise> addExerciseToSession({
    required String sessionId,
    required String exerciseId,
    required int sequenceOrder,
  });

  Future<WorkoutSet> addSet({
    required String sessionExerciseId,
    required double weight,
    required int reps,
    required int sequenceOrder,
  });

  Future<WorkoutSet> updateSet(WorkoutSet set);

  Future<void> deleteSet(String setId);
}
