import 'package:async/async.dart';
import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/local/app_database.dart';
import '../../domain/entities/active_workout_snapshot.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/session_exercise.dart';
import '../../domain/entities/workout_session.dart';
import '../../domain/entities/workout_set.dart';
import '../../domain/repositories/workout_repository.dart';

class OfflineFirstWorkoutRepository implements WorkoutRepository {
  OfflineFirstWorkoutRepository(this._database, this._supabase, this._uuid);

  final AppDatabase _database;
  final SupabaseClient _supabase;
  final Uuid _uuid;

  String? get _currentUserId => _supabase.auth.currentUser?.id;

  Stream<List<Exercise>> watchExercises() {
    final query = _database.select(_database.exercisesLocal)
      ..where((tbl) => tbl.deletedAt.isNull())
      ..orderBy([(tbl) => OrderingTerm.asc(tbl.name)]);

    return query.watch().map((rows) => rows.map(_mapExercise).toList());
  }

  Stream<List<WorkoutSession>> watchWorkoutSessions() {
    final userId = _currentUserId;
    if (userId == null) {
      return const Stream<List<WorkoutSession>>.empty();
    }

    final query = _database.select(_database.workoutSessionsLocal)
      ..where((tbl) => tbl.userId.equals(userId) & tbl.deletedAt.isNull())
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.startedAt)]);

    return query.watch().map((rows) => rows.map(_mapWorkoutSession).toList());
  }

  Stream<ActiveWorkoutSnapshot?> watchActiveWorkout() {
    final userId = _currentUserId;
    if (userId == null) {
      return const Stream<ActiveWorkoutSnapshot?>.empty();
    }

    final updates = StreamGroup.merge<void>([
      _database
          .tableUpdates(
            TableUpdateQuery.onTable(_database.workoutSessionsLocal),
          )
          .map((_) {}),
      _database
          .tableUpdates(
            TableUpdateQuery.onTable(_database.workoutSessionExercisesLocal),
          )
          .map((_) {}),
      _database
          .tableUpdates(TableUpdateQuery.onTable(_database.workoutSetsLocal))
          .map((_) {}),
      _database
          .tableUpdates(TableUpdateQuery.onTable(_database.exercisesLocal))
          .map((_) {}),
    ]);

    return (() async* {
      yield await getActiveWorkout();
      yield* updates.asyncMap((_) => getActiveWorkout());
    })();
  }

  Future<ActiveWorkoutSnapshot?> getActiveWorkout() async {
    final userId = _currentUserId;
    if (userId == null) {
      return null;
    }

    final sessionRow =
        await (_database.select(_database.workoutSessionsLocal)
              ..where(
                (tbl) =>
                    tbl.userId.equals(userId) &
                    tbl.completedAt.isNull() &
                    tbl.deletedAt.isNull(),
              )
              ..orderBy([(tbl) => OrderingTerm.desc(tbl.startedAt)]))
            .getSingleOrNull();

    if (sessionRow == null) {
      return null;
    }

    final session = _mapWorkoutSession(sessionRow);
    final exerciseRows =
        await (_database.select(_database.workoutSessionExercisesLocal)
              ..where(
                (tbl) =>
                    tbl.sessionId.equals(session.id) & tbl.deletedAt.isNull(),
              )
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
            .get();

    final exercises = <SessionExercise>[];
    final setsByExercise = <String, List<WorkoutSet>>{};

    for (final row in exerciseRows) {
      final exercise = row.exerciseId == null
          ? null
          : await (_database.select(_database.exercisesLocal)
                  ..where((tbl) => tbl.id.equals(row.exerciseId!)))
                .getSingleOrNull();

      exercises.add(
        SessionExercise(
          id: row.id,
          sessionId: row.sessionId,
          exerciseId: row.exerciseId ?? '',
          notes: row.notes,
          sequenceOrder: row.sequenceOrder,
          exercise: exercise == null ? null : _mapExercise(exercise),
        ),
      );

      final setRows =
          await (_database.select(_database.workoutSetsLocal)
                ..where(
                  (tbl) =>
                      tbl.sessionExerciseId.equals(row.id) &
                      tbl.deletedAt.isNull(),
                )
                ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
              .get();
      setsByExercise[row.id] = setRows.map(_mapWorkoutSet).toList();
    }

    return ActiveWorkoutSnapshot(
      session: session,
      exercises: exercises,
      sets: setsByExercise,
    );
  }

  Future<void> seedExercisesIfEmpty() async {
    final existing = await (_database.select(
      _database.exercisesLocal,
    )..limit(1)).getSingleOrNull();
    if (existing != null) {
      return;
    }

    final now = DateTime.now();
    final defaultExercises = [
      ('Barbell Bench Press', 'Chest'),
      ('Incline Dumbbell Press', 'Chest'),
      ('Deadlift', 'Back'),
      ('Squat', 'Legs'),
      ('Overhead Press', 'Shoulders'),
    ];

    await _database.batch((batch) {
      for (final (name, category) in defaultExercises) {
        batch.insert(
          _database.exercisesLocal,
          ExercisesLocalCompanion.insert(
            id: _uuid.v4(),
            name: name,
            category: Value(category),
            isSystem: const Value(true),
            createdAt: now,
            updatedAt: now,
          ),
          mode: InsertMode.insertOrIgnore,
        );
      }
    });
  }

  @override
  Future<List<Exercise>> getExercises() async {
    await seedExercisesIfEmpty();
    final rows =
        await (_database.select(_database.exercisesLocal)
              ..where((tbl) => tbl.deletedAt.isNull())
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.name)]))
            .get();
    return rows.map(_mapExercise).toList();
  }

  @override
  Future<List<WorkoutSession>> getWorkoutSessions() async {
    final userId = _currentUserId;
    if (userId == null) {
      return const [];
    }

    final rows =
        await (_database.select(_database.workoutSessionsLocal)
              ..where(
                (tbl) => tbl.userId.equals(userId) & tbl.deletedAt.isNull(),
              )
              ..orderBy([(tbl) => OrderingTerm.desc(tbl.startedAt)]))
            .get();
    return rows.map(_mapWorkoutSession).toList();
  }

  @override
  Future<WorkoutSession> startSession({required String name}) async {
    final userId = _currentUserId;
    if (userId == null) {
      throw StateError('No authenticated user available');
    }

    final now = DateTime.now();
    final sessionId = _uuid.v4();

    await _database
        .into(_database.workoutSessionsLocal)
        .insert(
          WorkoutSessionsLocalCompanion.insert(
            id: sessionId,
            userId: userId,
            name: name,
            startedAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        );

    return WorkoutSession(
      id: sessionId,
      userId: userId,
      name: name,
      startedAt: now,
    );
  }

  @override
  Future<WorkoutSession> completeSession(
    String sessionId, {
    String? notes,
  }) async {
    final now = DateTime.now();

    await (_database.update(
      _database.workoutSessionsLocal,
    )..where((tbl) => tbl.id.equals(sessionId))).write(
      WorkoutSessionsLocalCompanion(
        completedAt: Value(now),
        notes: Value(notes),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatuses.pendingUpdate),
      ),
    );

    final session = await (_database.select(
      _database.workoutSessionsLocal,
    )..where((tbl) => tbl.id.equals(sessionId))).getSingle();
    return _mapWorkoutSession(session);
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    final now = DateTime.now();
    await (_database.update(
      _database.workoutSessionsLocal,
    )..where((tbl) => tbl.id.equals(sessionId))).write(
      WorkoutSessionsLocalCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatuses.pendingDelete),
      ),
    );
  }

  @override
  Future<SessionExercise> addExerciseToSession({
    required String sessionId,
    required String exerciseId,
    required int sequenceOrder,
  }) async {
    final now = DateTime.now();
    final exercise = await (_database.select(
      _database.exercisesLocal,
    )..where((tbl) => tbl.id.equals(exerciseId))).getSingle();

    final sessionExerciseId = _uuid.v4();
    await _database
        .into(_database.workoutSessionExercisesLocal)
        .insert(
          WorkoutSessionExercisesLocalCompanion.insert(
            id: sessionExerciseId,
            sessionId: sessionId,
            exerciseId: Value(exerciseId),
            exerciseName: exercise.name,
            sequenceOrder: Value(sequenceOrder),
            createdAt: now,
            updatedAt: now,
          ),
        );

    return SessionExercise(
      id: sessionExerciseId,
      sessionId: sessionId,
      exerciseId: exerciseId,
      sequenceOrder: sequenceOrder,
      exercise: _mapExercise(exercise),
    );
  }

  @override
  Future<WorkoutSet> addSet({
    required String sessionExerciseId,
    required double weight,
    required int reps,
    required int sequenceOrder,
  }) async {
    final now = DateTime.now();
    final setId = _uuid.v4();

    await _database
        .into(_database.workoutSetsLocal)
        .insert(
          WorkoutSetsLocalCompanion.insert(
            id: setId,
            sessionExerciseId: sessionExerciseId,
            weight: Value(weight),
            reps: Value(reps),
            sequenceOrder: Value(sequenceOrder),
            createdAt: now,
            updatedAt: now,
          ),
        );

    return WorkoutSet(
      id: setId,
      sessionExerciseId: sessionExerciseId,
      weight: weight,
      reps: reps,
      isCompleted: false,
      sequenceOrder: sequenceOrder,
      createdAt: now,
    );
  }

  @override
  Future<WorkoutSet> updateSet(WorkoutSet set) async {
    final now = DateTime.now();
    await (_database.update(
      _database.workoutSetsLocal,
    )..where((tbl) => tbl.id.equals(set.id))).write(
      WorkoutSetsLocalCompanion(
        weight: Value(set.weight),
        reps: Value(set.reps),
        isCompleted: Value(set.isCompleted),
        sequenceOrder: Value(set.sequenceOrder),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatuses.pendingUpdate),
      ),
    );

    return set.copyWith(createdAt: set.createdAt);
  }

  @override
  Future<void> deleteSet(String setId) async {
    final now = DateTime.now();
    await (_database.update(
      _database.workoutSetsLocal,
    )..where((tbl) => tbl.id.equals(setId))).write(
      WorkoutSetsLocalCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatuses.pendingDelete),
      ),
    );
  }

  Exercise _mapExercise(ExercisesLocalData row) {
    return Exercise(
      id: row.id,
      name: row.name,
      category: row.category,
      description: row.description,
      createdBy: row.createdBy,
      createdAt: row.createdAt,
    );
  }

  WorkoutSession _mapWorkoutSession(WorkoutSessionsLocalData row) {
    return WorkoutSession(
      id: row.id,
      userId: row.userId,
      name: row.name,
      startedAt: row.startedAt,
      completedAt: row.completedAt,
      notes: row.notes,
    );
  }

  WorkoutSet _mapWorkoutSet(WorkoutSetsLocalData row) {
    return WorkoutSet(
      id: row.id,
      sessionExerciseId: row.sessionExerciseId,
      weight: row.weight,
      reps: row.reps,
      isCompleted: row.isCompleted,
      sequenceOrder: row.sequenceOrder,
      createdAt: row.createdAt,
    );
  }
}
