import 'dart:convert';

import 'package:async/async.dart';
import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/local/app_database.dart';
import '../../../../core/sync/sync_queue.dart';
import '../../domain/exercise_catalog.dart';
import '../../domain/entities/active_workout_snapshot.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/exercise_history_entry.dart';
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

  Stream<ActiveWorkoutSnapshot?> watchWorkoutSnapshot(String sessionId) {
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
      yield await getWorkoutSnapshot(sessionId);
      yield* updates.asyncMap((_) => getWorkoutSnapshot(sessionId));
    })();
  }

  Stream<List<ExerciseHistoryEntry>> watchExerciseHistory(String exerciseId) {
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
    ]);

    return (() async* {
      yield await getExerciseHistory(exerciseId);
      yield* updates.asyncMap((_) => getExerciseHistory(exerciseId));
    })();
  }

  Future<ActiveWorkoutSnapshot?> getActiveWorkout() async {
    final userId = _currentUserId;
    if (userId == null) {
      return null;
    }

    await _normalizeActiveSessions(userId);

    final sessionRows =
        await (_database.select(_database.workoutSessionsLocal)
              ..where(
                (tbl) =>
                    tbl.userId.equals(userId) &
                    tbl.completedAt.isNull() &
                    tbl.deletedAt.isNull(),
              )
              ..orderBy([(tbl) => OrderingTerm.desc(tbl.startedAt)])
              ..limit(1))
            .get();

    final sessionRow = sessionRows.isEmpty ? null : sessionRows.first;

    if (sessionRow == null) {
      return null;
    }

    return _buildWorkoutSnapshotFromSessionRow(sessionRow);
  }

  Future<ActiveWorkoutSnapshot?> getWorkoutSnapshot(String sessionId) async {
    final sessionRow =
        await (_database.select(_database.workoutSessionsLocal)..where(
              (tbl) => tbl.id.equals(sessionId) & tbl.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (sessionRow == null) {
      return null;
    }

    return _buildWorkoutSnapshotFromSessionRow(sessionRow);
  }

  Future<ActiveWorkoutSnapshot> _buildWorkoutSnapshotFromSessionRow(
    WorkoutSessionsLocalData sessionRow,
  ) async {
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
      final setRows =
          await (_database.select(_database.workoutSetsLocal)
                ..where(
                  (tbl) =>
                      tbl.sessionExerciseId.equals(row.id) &
                      tbl.deletedAt.isNull(),
                )
                ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
              .get();
      final mappedSets = setRows.map(_mapWorkoutSet).toList();
      final exercise = row.exerciseId == null
          ? null
          : await (_database.select(_database.exercisesLocal)
                  ..where((tbl) => tbl.id.equals(row.exerciseId!)))
                .getSingleOrNull();
      final previousBestSet = row.exerciseId == null
          ? null
          : await _getPreviousBestSetForExercise(row.exerciseId!);

      exercises.add(
        SessionExercise(
          id: row.id,
          sessionId: row.sessionId,
          exerciseId: row.exerciseId ?? '',
          sourceRoutineDayExerciseId: row.sourceRoutineDayExerciseId,
          targetSets: row.targetSets,
          targetReps: row.targetReps,
          targetWeightKg: row.targetWeightKg,
          restSeconds: row.restSeconds,
          notes: row.notes,
          sequenceOrder: row.sequenceOrder,
          exercise: exercise == null ? null : _mapExercise(exercise),
          previousBestSet: previousBestSet,
          isCompleted:
              mappedSets.isNotEmpty &&
              mappedSets.every((set) => set.isCompleted),
        ),
      );
      setsByExercise[row.id] = mappedSets;
    }

    return ActiveWorkoutSnapshot(
      session: session,
      exercises: exercises,
      sets: setsByExercise,
    );
  }

  Future<void> seedExercisesIfEmpty() async {
    final now = DateTime.now();

    await _database.batch((batch) {
      for (final exercise in defaultExerciseCatalog) {
        batch.insert(
          _database.exercisesLocal,
          ExercisesLocalCompanion.insert(
            id: exercise.id,
            name: exercise.name,
            category: Value(exercise.category),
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

  Future<List<ExerciseHistoryEntry>> getExerciseHistory(
    String exerciseId,
  ) async {
    final userId = _currentUserId;
    if (userId == null || exerciseId.isEmpty) {
      return const [];
    }

    final historyRows =
        await (_database.select(_database.workoutSessionExercisesLocal).join([
                innerJoin(
                  _database.workoutSessionsLocal,
                  _database.workoutSessionsLocal.id.equalsExp(
                    _database.workoutSessionExercisesLocal.sessionId,
                  ),
                ),
              ])
              ..where(
                _database.workoutSessionExercisesLocal.exerciseId.equals(
                      exerciseId,
                    ) &
                    _database.workoutSessionExercisesLocal.deletedAt.isNull() &
                    _database.workoutSessionsLocal.userId.equals(userId) &
                    _database.workoutSessionsLocal.completedAt.isNotNull() &
                    _database.workoutSessionsLocal.deletedAt.isNull(),
              )
              ..orderBy([
                OrderingTerm.desc(_database.workoutSessionsLocal.completedAt),
                OrderingTerm.desc(_database.workoutSessionsLocal.startedAt),
              ]))
            .get();

    final entries = <ExerciseHistoryEntry>[];
    for (final row in historyRows) {
      final sessionRow = row.readTable(_database.workoutSessionsLocal);
      final sessionExerciseRow = row.readTable(
        _database.workoutSessionExercisesLocal,
      );
      final setRows =
          await (_database.select(_database.workoutSetsLocal)
                ..where(
                  (tbl) =>
                      tbl.sessionExerciseId.equals(sessionExerciseRow.id) &
                      tbl.deletedAt.isNull(),
                )
                ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
              .get();
      final mappedSets = setRows.map(_mapWorkoutSet).toList();
      final bestSet = mappedSets.isEmpty
          ? null
          : (List<WorkoutSet>.from(mappedSets)..sort((a, b) {
                  final weightOrder = b.weight.compareTo(a.weight);
                  if (weightOrder != 0) {
                    return weightOrder;
                  }
                  final repsOrder = b.reps.compareTo(a.reps);
                  if (repsOrder != 0) {
                    return repsOrder;
                  }
                  return a.sequenceOrder.compareTo(b.sequenceOrder);
                }))
                .first;

      entries.add(
        ExerciseHistoryEntry(
          sessionId: sessionRow.id,
          sessionName: sessionRow.name,
          exerciseId: exerciseId,
          exerciseName: sessionExerciseRow.exerciseName,
          completedAt: sessionRow.completedAt!,
          sets: mappedSets,
          bestSet: bestSet,
          totalVolume: mappedSets.fold(
            0,
            (sum, set) => sum + (set.weight * set.reps),
          ),
        ),
      );
    }

    return entries;
  }

  @override
  Future<WorkoutSession> startSession({required String name}) async {
    final userId = _currentUserId;
    if (userId == null) {
      throw StateError('No authenticated user available');
    }

    await _normalizeActiveSessions(userId);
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
            activeDurationSeconds: const Value(0),
            timerStartedAt: Value(now),
            createdAt: now,
            updatedAt: now,
          ),
        );

    return WorkoutSession(
      id: sessionId,
      userId: userId,
      name: name,
      routineDayId: null,
      startedAt: now,
      activeDurationSeconds: 0,
      timerStartedAt: now,
    );
  }

  @override
  Future<ActiveWorkoutSnapshot> startSessionFromRoutineDay({
    required String routineDayId,
  }) async {
    final userId = _currentUserId;
    if (userId == null) {
      throw StateError('No authenticated user available');
    }

    await _normalizeActiveSessions(userId);
    final dayRow =
        await (_database.select(_database.routineDaysLocal)..where(
              (tbl) => tbl.id.equals(routineDayId) & tbl.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (dayRow == null) {
      throw StateError('Routine day not found');
    }

    final routineExerciseRows =
        await (_database.select(_database.routineDayExercisesLocal)
              ..where(
                (tbl) =>
                    tbl.routineDayId.equals(routineDayId) &
                    tbl.deletedAt.isNull(),
              )
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
            .get();

    final now = DateTime.now();
    final sessionId = _uuid.v4();
    await _database.transaction(() async {
      await _database
          .into(_database.workoutSessionsLocal)
          .insert(
            WorkoutSessionsLocalCompanion.insert(
              id: sessionId,
              userId: userId,
              name: dayRow.title,
              routineDayId: Value(routineDayId),
              startedAt: now,
              activeDurationSeconds: const Value(0),
              timerStartedAt: Value(now),
              createdAt: now,
              updatedAt: now,
            ),
          );

      for (final row in routineExerciseRows) {
        final sessionExerciseId = _uuid.v4();
        final previousSessionSets = row.exerciseId == null
            ? const <WorkoutSet>[]
            : await _getLastCompletedSessionSetsForExercise(row.exerciseId!);
        final fallbackSet = previousSessionSets.isEmpty
            ? null
            : previousSessionSets.last;
        final seededSetCount = row.targetSets <= 0 ? 1 : row.targetSets;

        await _database
            .into(_database.workoutSessionExercisesLocal)
            .insert(
              WorkoutSessionExercisesLocalCompanion.insert(
                id: sessionExerciseId,
                sessionId: sessionId,
                exerciseId: Value(row.exerciseId),
                sourceRoutineDayExerciseId: Value(row.id),
                exerciseName: row.exerciseName,
                targetSets: Value(row.targetSets),
                targetReps: Value(row.targetReps),
                targetWeightKg: Value(row.targetWeightKg),
                restSeconds: Value(row.restSeconds),
                sequenceOrder: Value(row.sequenceOrder),
                createdAt: now,
                updatedAt: now,
              ),
            );

        for (var index = 0; index < seededSetCount; index++) {
          final seededSet = previousSessionSets.length > index
              ? previousSessionSets[index]
              : fallbackSet;
          await _database
              .into(_database.workoutSetsLocal)
              .insert(
                WorkoutSetsLocalCompanion.insert(
                  id: _uuid.v4(),
                  sessionExerciseId: sessionExerciseId,
                  weight: Value(seededSet?.weight ?? row.targetWeightKg ?? 0),
                  reps: Value(seededSet?.reps ?? 0),
                  sequenceOrder: Value(index),
                  createdAt: now,
                  updatedAt: now,
                ),
              );
        }
      }
    });

    final snapshot = await getActiveWorkout();
    if (snapshot == null) {
      throw StateError('Failed to create active workout snapshot');
    }
    return snapshot;
  }

  @override
  Future<WorkoutSession> completeSession(
    String sessionId, {
    String? notes,
  }) async {
    final now = DateTime.now();
    final currentSession = await (_database.select(
      _database.workoutSessionsLocal,
    )..where((tbl) => tbl.id.equals(sessionId))).getSingle();

    await (_database.update(
      _database.workoutSessionsLocal,
    )..where((tbl) => tbl.id.equals(sessionId))).write(
      WorkoutSessionsLocalCompanion(
        activeDurationSeconds: Value(
          _finalizedActiveDurationSeconds(
            currentSession.activeDurationSeconds,
            currentSession.timerStartedAt,
            now,
          ),
        ),
        timerStartedAt: const Value(null),
        completedAt: Value(now),
        notes: Value(notes),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatuses.pendingUpdate),
      ),
    );

    await _enqueueUniqueSyncOperation(
      operation: SyncOperations.uploadCompletedWorkout,
      entityId: sessionId,
    );

    final session = await (_database.select(
      _database.workoutSessionsLocal,
    )..where((tbl) => tbl.id.equals(sessionId))).getSingle();
    return _mapWorkoutSession(session);
  }

  @override
  Future<void> pauseSessionTimer(String sessionId) async {
    final now = DateTime.now();
    final session =
        await (_database.select(_database.workoutSessionsLocal)..where(
              (tbl) => tbl.id.equals(sessionId) & tbl.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (session == null ||
        session.completedAt != null ||
        session.timerStartedAt == null) {
      return;
    }

    await (_database.update(
      _database.workoutSessionsLocal,
    )..where((tbl) => tbl.id.equals(sessionId))).write(
      WorkoutSessionsLocalCompanion(
        activeDurationSeconds: Value(
          _finalizedActiveDurationSeconds(
            session.activeDurationSeconds,
            session.timerStartedAt,
            now,
          ),
        ),
        timerStartedAt: const Value(null),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatuses.pendingUpdate),
      ),
    );
  }

  @override
  Future<void> resumeSessionTimer(String sessionId) async {
    final now = DateTime.now();
    final session =
        await (_database.select(_database.workoutSessionsLocal)..where(
              (tbl) => tbl.id.equals(sessionId) & tbl.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (session == null ||
        session.completedAt != null ||
        session.timerStartedAt != null) {
      return;
    }

    await (_database.update(
      _database.workoutSessionsLocal,
    )..where((tbl) => tbl.id.equals(sessionId))).write(
      WorkoutSessionsLocalCompanion(
        timerStartedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatuses.pendingUpdate),
      ),
    );
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    final session = await (_database.select(
      _database.workoutSessionsLocal,
    )..where((tbl) => tbl.id.equals(sessionId))).getSingleOrNull();
    if (session != null && session.completedAt != null) {
      await _enqueueUniqueSyncOperation(
        operation: SyncOperations.deleteCompletedWorkout,
        entityId: session.id,
      );
    }

    await _markSessionTreeDeleted(sessionId);
  }

  Future<void> _markSessionTreeDeleted(String sessionId) async {
    final now = DateTime.now();
    await _database.transaction(() async {
      final sessionExerciseRows =
          await (_database.select(_database.workoutSessionExercisesLocal)
                ..where(
                  (tbl) =>
                      tbl.sessionId.equals(sessionId) & tbl.deletedAt.isNull(),
                ))
              .get();

      for (final sessionExercise in sessionExerciseRows) {
        await (_database.update(_database.workoutSetsLocal)..where(
              (tbl) =>
                  tbl.sessionExerciseId.equals(sessionExercise.id) &
                  tbl.deletedAt.isNull(),
            ))
            .write(
              WorkoutSetsLocalCompanion(
                deletedAt: Value(now),
                updatedAt: Value(now),
                syncStatus: const Value(SyncStatuses.pendingDelete),
              ),
            );
      }

      await (_database.update(_database.workoutSessionExercisesLocal)..where(
            (tbl) => tbl.sessionId.equals(sessionId) & tbl.deletedAt.isNull(),
          ))
          .write(
            WorkoutSessionExercisesLocalCompanion(
              deletedAt: Value(now),
              updatedAt: Value(now),
              syncStatus: const Value(SyncStatuses.pendingDelete),
            ),
          );

      await (_database.update(
        _database.workoutSessionsLocal,
      )..where((tbl) => tbl.id.equals(sessionId))).write(
        WorkoutSessionsLocalCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncStatus: const Value(SyncStatuses.pendingDelete),
        ),
      );
    });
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
      sourceRoutineDayExerciseId: null,
      targetSets: 0,
      targetReps: '',
      targetWeightKg: null,
      restSeconds: null,
      sequenceOrder: sequenceOrder,
      exercise: _mapExercise(exercise),
      previousBestSet: await _getPreviousBestSetForExercise(exerciseId),
      isCompleted: false,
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

  Future<void> syncRoutineDayToActiveSession(String routineDayId) async {
    final userId = _currentUserId;
    if (userId == null) {
      return;
    }

    final session =
        await (_database.select(_database.workoutSessionsLocal)..where(
              (tbl) =>
                  tbl.userId.equals(userId) &
                  tbl.routineDayId.equals(routineDayId) &
                  tbl.completedAt.isNull() &
                  tbl.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (session == null) {
      return;
    }

    final now = DateTime.now();
    final routineExerciseRows =
        await (_database.select(_database.routineDayExercisesLocal)
              ..where(
                (tbl) =>
                    tbl.routineDayId.equals(routineDayId) &
                    tbl.deletedAt.isNull(),
              )
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
            .get();
    final sessionExerciseRows =
        await (_database.select(_database.workoutSessionExercisesLocal)
              ..where(
                (tbl) =>
                    tbl.sessionId.equals(session.id) & tbl.deletedAt.isNull(),
              )
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
            .get();

    final routineById = {
      for (final exercise in routineExerciseRows) exercise.id: exercise,
    };
    final sessionBySourceId = {
      for (final exercise in sessionExerciseRows)
        if (exercise.sourceRoutineDayExerciseId != null)
          exercise.sourceRoutineDayExerciseId!: exercise,
    };

    await _database.transaction(() async {
      for (final routineExercise in routineExerciseRows) {
        final existing = sessionBySourceId[routineExercise.id];

        if (existing == null) {
          final sessionExerciseId = _uuid.v4();
          final previousSessionSets = routineExercise.exerciseId == null
              ? const <WorkoutSet>[]
              : await _getLastCompletedSessionSetsForExercise(
                  routineExercise.exerciseId!,
                );
          final fallbackSet = previousSessionSets.isEmpty
              ? null
              : previousSessionSets.last;
          final seededSetCount = routineExercise.targetSets <= 0
              ? 1
              : routineExercise.targetSets;

          await _database
              .into(_database.workoutSessionExercisesLocal)
              .insert(
                WorkoutSessionExercisesLocalCompanion.insert(
                  id: sessionExerciseId,
                  sessionId: session.id,
                  exerciseId: Value(routineExercise.exerciseId),
                  sourceRoutineDayExerciseId: Value(routineExercise.id),
                  exerciseName: routineExercise.exerciseName,
                  targetSets: Value(routineExercise.targetSets),
                  targetReps: Value(routineExercise.targetReps),
                  targetWeightKg: Value(routineExercise.targetWeightKg),
                  restSeconds: Value(routineExercise.restSeconds),
                  sequenceOrder: Value(routineExercise.sequenceOrder),
                  createdAt: now,
                  updatedAt: now,
                  syncStatus: const Value(SyncStatuses.pendingUpdate),
                ),
              );

          for (var index = 0; index < seededSetCount; index++) {
            final seededSet = previousSessionSets.length > index
                ? previousSessionSets[index]
                : fallbackSet;
            await _database
                .into(_database.workoutSetsLocal)
                .insert(
                  WorkoutSetsLocalCompanion.insert(
                    id: _uuid.v4(),
                    sessionExerciseId: sessionExerciseId,
                    weight: Value(
                      seededSet?.weight ?? routineExercise.targetWeightKg ?? 0,
                    ),
                    reps: Value(seededSet?.reps ?? 0),
                    sequenceOrder: Value(index),
                    createdAt: now,
                    updatedAt: now,
                    syncStatus: const Value(SyncStatuses.pendingUpdate),
                  ),
                );
          }
          continue;
        }

        await (_database.update(
          _database.workoutSessionExercisesLocal,
        )..where((tbl) => tbl.id.equals(existing.id))).write(
          WorkoutSessionExercisesLocalCompanion(
            exerciseId: Value(routineExercise.exerciseId),
            exerciseName: Value(routineExercise.exerciseName),
            targetSets: Value(routineExercise.targetSets),
            targetReps: Value(routineExercise.targetReps),
            targetWeightKg: Value(routineExercise.targetWeightKg),
            restSeconds: Value(routineExercise.restSeconds),
            sequenceOrder: Value(routineExercise.sequenceOrder),
            updatedAt: Value(now),
            syncStatus: const Value(SyncStatuses.pendingUpdate),
          ),
        );

        final existingSets =
            await (_database.select(_database.workoutSetsLocal)
                  ..where(
                    (tbl) =>
                        tbl.sessionExerciseId.equals(existing.id) &
                        tbl.deletedAt.isNull(),
                  )
                  ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
                .get();
        final desiredSetCount = routineExercise.targetSets <= 0
            ? 1
            : routineExercise.targetSets;

        if (existingSets.length < desiredSetCount) {
          final previousSessionSets = routineExercise.exerciseId == null
              ? const <WorkoutSet>[]
              : await _getLastCompletedSessionSetsForExercise(
                  routineExercise.exerciseId!,
                );
          final fallbackSet = previousSessionSets.isEmpty
              ? null
              : previousSessionSets.last;

          for (
            var index = existingSets.length;
            index < desiredSetCount;
            index++
          ) {
            final seededSet = previousSessionSets.length > index
                ? previousSessionSets[index]
                : fallbackSet;
            await _database
                .into(_database.workoutSetsLocal)
                .insert(
                  WorkoutSetsLocalCompanion.insert(
                    id: _uuid.v4(),
                    sessionExerciseId: existing.id,
                    weight: Value(
                      seededSet?.weight ?? routineExercise.targetWeightKg ?? 0,
                    ),
                    reps: Value(seededSet?.reps ?? 0),
                    sequenceOrder: Value(index),
                    createdAt: now,
                    updatedAt: now,
                    syncStatus: const Value(SyncStatuses.pendingUpdate),
                  ),
                );
          }
        }
      }

      for (final sessionExercise in sessionExerciseRows) {
        final sourceId = sessionExercise.sourceRoutineDayExerciseId;
        if (sourceId == null || routineById.containsKey(sourceId)) {
          continue;
        }

        await (_database.update(_database.workoutSetsLocal)..where(
              (tbl) =>
                  tbl.sessionExerciseId.equals(sessionExercise.id) &
                  tbl.deletedAt.isNull(),
            ))
            .write(
              WorkoutSetsLocalCompanion(
                deletedAt: Value(now),
                updatedAt: Value(now),
                syncStatus: const Value(SyncStatuses.pendingDelete),
              ),
            );

        await (_database.update(
          _database.workoutSessionExercisesLocal,
        )..where((tbl) => tbl.id.equals(sessionExercise.id))).write(
          WorkoutSessionExercisesLocalCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
            syncStatus: const Value(SyncStatuses.pendingDelete),
          ),
        );
      }
    });
  }

  Exercise _mapExercise(ExercisesLocalData row) {
    return Exercise(
      id: row.id,
      name: row.name,
      category: normalizeExerciseCategory(row.category),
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
      routineDayId: row.routineDayId,
      startedAt: row.startedAt,
      activeDurationSeconds: row.activeDurationSeconds,
      timerStartedAt: row.timerStartedAt,
      completedAt: row.completedAt,
      notes: row.notes,
    );
  }

  int _finalizedActiveDurationSeconds(
    int accumulatedSeconds,
    DateTime? timerStartedAt,
    DateTime now,
  ) {
    if (timerStartedAt == null) {
      return accumulatedSeconds;
    }
    return accumulatedSeconds + now.difference(timerStartedAt).inSeconds;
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

  Future<WorkoutSet?> _getPreviousBestSetForExercise(String exerciseId) async {
    final userId = _currentUserId;
    if (userId == null) {
      return null;
    }

    final previousSessionExerciseRows =
        await (_database.select(_database.workoutSessionExercisesLocal).join([
                innerJoin(
                  _database.workoutSessionsLocal,
                  _database.workoutSessionsLocal.id.equalsExp(
                    _database.workoutSessionExercisesLocal.sessionId,
                  ),
                ),
              ])
              ..where(
                _database.workoutSessionExercisesLocal.exerciseId.equals(
                      exerciseId,
                    ) &
                    _database.workoutSessionExercisesLocal.deletedAt.isNull() &
                    _database.workoutSessionsLocal.userId.equals(userId) &
                    _database.workoutSessionsLocal.completedAt.isNotNull() &
                    _database.workoutSessionsLocal.deletedAt.isNull(),
              )
              ..orderBy([
                OrderingTerm.desc(_database.workoutSessionsLocal.completedAt),
                OrderingTerm.desc(_database.workoutSessionsLocal.startedAt),
                OrderingTerm.asc(
                  _database.workoutSessionExercisesLocal.sequenceOrder,
                ),
              ])
              ..limit(1))
            .get();

    if (previousSessionExerciseRows.isEmpty) {
      return null;
    }

    final previousSessionExerciseRow = previousSessionExerciseRows.first
        .readTable(_database.workoutSessionExercisesLocal);

    final setRows =
        await (_database.select(_database.workoutSetsLocal)
              ..where(
                (tbl) =>
                    tbl.sessionExerciseId.equals(
                      previousSessionExerciseRow.id,
                    ) &
                    tbl.deletedAt.isNull(),
              )
              ..orderBy([
                (tbl) => OrderingTerm.desc(tbl.weight),
                (tbl) => OrderingTerm.desc(tbl.reps),
                (tbl) => OrderingTerm.asc(tbl.sequenceOrder),
              ])
              ..limit(1))
            .get();

    if (setRows.isEmpty) {
      return null;
    }

    return _mapWorkoutSet(setRows.first);
  }

  Future<List<WorkoutSet>> _getLastCompletedSessionSetsForExercise(
    String exerciseId,
  ) async {
    final userId = _currentUserId;
    if (userId == null) {
      return const [];
    }

    final previousSessionExerciseRows =
        await (_database.select(_database.workoutSessionExercisesLocal).join([
                innerJoin(
                  _database.workoutSessionsLocal,
                  _database.workoutSessionsLocal.id.equalsExp(
                    _database.workoutSessionExercisesLocal.sessionId,
                  ),
                ),
              ])
              ..where(
                _database.workoutSessionExercisesLocal.exerciseId.equals(
                      exerciseId,
                    ) &
                    _database.workoutSessionExercisesLocal.deletedAt.isNull() &
                    _database.workoutSessionsLocal.userId.equals(userId) &
                    _database.workoutSessionsLocal.completedAt.isNotNull() &
                    _database.workoutSessionsLocal.deletedAt.isNull(),
              )
              ..orderBy([
                OrderingTerm.desc(_database.workoutSessionsLocal.completedAt),
                OrderingTerm.desc(_database.workoutSessionsLocal.startedAt),
                OrderingTerm.asc(
                  _database.workoutSessionExercisesLocal.sequenceOrder,
                ),
              ])
              ..limit(1))
            .get();

    if (previousSessionExerciseRows.isEmpty) {
      return const [];
    }

    final previousSessionExerciseRow = previousSessionExerciseRows.first
        .readTable(_database.workoutSessionExercisesLocal);

    final setRows =
        await (_database.select(_database.workoutSetsLocal)
              ..where(
                (tbl) =>
                    tbl.sessionExerciseId.equals(
                      previousSessionExerciseRow.id,
                    ) &
                    tbl.deletedAt.isNull(),
              )
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
            .get();

    return setRows.map(_mapWorkoutSet).toList();
  }

  Future<void> _normalizeActiveSessions(String userId) async {
    final activeSessionRows =
        await (_database.select(_database.workoutSessionsLocal)
              ..where(
                (tbl) =>
                    tbl.userId.equals(userId) &
                    tbl.completedAt.isNull() &
                    tbl.deletedAt.isNull(),
              )
              ..orderBy([(tbl) => OrderingTerm.desc(tbl.startedAt)]))
            .get();

    if (activeSessionRows.length <= 1) {
      return;
    }

    for (final duplicate in activeSessionRows.skip(1)) {
      await _markSessionTreeDeleted(duplicate.id);
    }
  }

  Future<void> _enqueueUniqueSyncOperation({
    required String operation,
    required String entityId,
    Map<String, dynamic>? payload,
  }) async {
    await (_database.delete(_database.syncQueueLocal)..where(
          (tbl) =>
              tbl.operation.equals(operation) & tbl.entityId.equals(entityId),
        ))
        .go();

    await _database
        .into(_database.syncQueueLocal)
        .insert(
          SyncQueueLocalCompanion.insert(
            id: _uuid.v4(),
            operation: operation,
            entityId: entityId,
            payload: Value(payload == null ? null : jsonEncode(payload)),
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        );
  }
}
