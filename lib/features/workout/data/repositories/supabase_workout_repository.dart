import '../../domain/entities/active_workout_snapshot.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/session_exercise.dart';
import '../../domain/entities/workout_session.dart';
import '../../domain/entities/workout_set.dart';
import '../../domain/repositories/workout_repository.dart';
import '../datasources/workout_remote_data_source.dart';

class SupabaseWorkoutRepository implements WorkoutRepository {
  SupabaseWorkoutRepository(this._remoteDataSource);

  final WorkoutRemoteDataSource _remoteDataSource;

  @override
  Future<List<Exercise>> getExercises() {
    return _remoteDataSource.getExercises();
  }

  @override
  Future<List<WorkoutSession>> getWorkoutSessions() {
    return _remoteDataSource.getWorkoutSessions();
  }

  @override
  Future<WorkoutSession> startSession({required String name}) {
    return _remoteDataSource.startSession(name: name);
  }

  @override
  Future<ActiveWorkoutSnapshot> startSessionFromRoutineDay({
    required String routineDayId,
  }) {
    throw UnimplementedError(
      'SupabaseWorkoutRepository is no longer the active path for workout sessions.',
    );
  }

  @override
  Future<void> pauseSessionTimer(String sessionId) async {}

  @override
  Future<void> resumeSessionTimer(String sessionId) async {}

  @override
  Future<WorkoutSession> completeSession(String sessionId, {String? notes}) {
    return _remoteDataSource.completeSession(sessionId, notes: notes);
  }

  @override
  Future<void> deleteSession(String sessionId) {
    return _remoteDataSource.deleteSession(sessionId);
  }

  @override
  Future<SessionExercise> addExerciseToSession({
    required String sessionId,
    required String exerciseId,
    required int sequenceOrder,
  }) {
    return _remoteDataSource.addExerciseToSession(
      sessionId: sessionId,
      exerciseId: exerciseId,
      sequenceOrder: sequenceOrder,
    );
  }

  @override
  Future<WorkoutSet> addSet({
    required String sessionExerciseId,
    required double weight,
    required int reps,
    required int sequenceOrder,
  }) {
    return _remoteDataSource.addSet(
      sessionExerciseId: sessionExerciseId,
      weight: weight,
      reps: reps,
      sequenceOrder: sequenceOrder,
    );
  }

  @override
  Future<WorkoutSet> updateSet(WorkoutSet set) {
    return _remoteDataSource.updateSet(set);
  }

  @override
  Future<void> deleteSet(String setId) {
    return _remoteDataSource.deleteSet(setId);
  }
}
