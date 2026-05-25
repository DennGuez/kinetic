import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../local/app_database.dart';
import '../../features/routines/domain/routine_weekdays.dart';
import '../../features/workout/domain/exercise_catalog.dart';

class SyncService {
  SyncService(this._database, this._supabase);

  final AppDatabase _database;
  final SupabaseClient _supabase;

  String? get _userId => _supabase.auth.currentUser?.id;

  Future<void> syncNow() async {
    final userId = _userId;
    if (userId == null) {
      return;
    }

    try {
      await pullRemoteToLocal(userId);
      await pushLocalToRemote(userId);
      await pullRemoteToLocal(userId);
    } catch (error, stackTrace) {
      if (isRecoverableSchemaError(error)) {
        debugPrint(
          'SyncService: skipped remote sync because the Supabase schema is not deployed yet: $error',
        );
        return;
      }
      debugPrint('SyncService.syncNow failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static bool isRecoverableSchemaError(Object error) {
    if (error is! PostgrestException) {
      return false;
    }

    return error.code == 'PGRST205' ||
        error.code == 'PGRST204' ||
        error.code == '42P01' ||
        error.code == '42703';
  }

  Future<void> pullRemoteToLocal(String userId) async {
    await _pullProfile(userId);
    await _pullExercises(userId);
    await _pullRoutines(userId);
    await _pullWorkoutSessions(userId);
  }

  Future<void> pushLocalToRemote(String userId) async {
    await _pushProfiles(userId);
    await _pushExercises(userId);
    await _pushRoutines(userId);
    await _pushRoutineDays();
    await _pushRoutineDayExercises(userId);
    await _pushWorkoutSessions(userId);
    await _pushWorkoutSessionExercises(userId);
    await _pushWorkoutSets();

    await _deleteWorkoutSets();
    await _deleteWorkoutSessionExercises();
    await _deleteWorkoutSessions();
    await _deleteRoutineDayExercises();
    await _deleteRoutineDays();
    await _deleteRoutines();
    await _deleteExercises();
  }

  Future<void> _pullProfile(String userId) async {
    final response = await _supabase
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (response == null) {
      return;
    }

    await _database
        .into(_database.profilesLocal)
        .insertOnConflictUpdate(
          ProfilesLocalCompanion.insert(
            id: response['id'] as String,
            displayName: Value(response['display_name'] as String?),
            avatarUrl: Value(response['avatar_url'] as String?),
            weightUnit: Value((response['weight_unit'] as String?) ?? 'kg'),
            membershipLabel: Value(
              (response['membership_label'] as String?) ?? 'Pro Member',
            ),
            createdAt: _parseDate(response['created_at']) ?? DateTime.now(),
            updatedAt: _parseDate(response['updated_at']) ?? DateTime.now(),
            syncStatus: const Value(SyncStatuses.synced),
            lastSyncedAt: Value(DateTime.now()),
          ),
        );
  }

  Future<void> _pullExercises(String userId) async {
    final response = await _supabase
        .from('exercises')
        .select()
        .or('created_by.is.null,created_by.eq.$userId');

    for (final item in response as List) {
      final row = item as Map<String, dynamic>;
      final createdBy = row['created_by'] as String?;
      await _database
          .into(_database.exercisesLocal)
          .insertOnConflictUpdate(
            ExercisesLocalCompanion.insert(
              id: row['id'] as String,
              createdBy: Value(createdBy),
              name: row['name'] as String,
              category: Value(
                normalizeExerciseCategory(row['category'] as String?),
              ),
              description: Value(row['description'] as String?),
              isSystem: Value(createdBy == null),
              createdAt: _parseDate(row['created_at']) ?? DateTime.now(),
              updatedAt: _parseDate(row['updated_at']) ?? DateTime.now(),
              syncStatus: const Value(SyncStatuses.synced),
              lastSyncedAt: Value(DateTime.now()),
            ),
          );
    }
  }

  Future<void> _pullRoutines(String userId) async {
    final routines = await _supabase
        .from('routines')
        .select()
        .eq('user_id', userId);

    for (final item in routines as List) {
      final row = item as Map<String, dynamic>;
      await _database
          .into(_database.routinesLocal)
          .insertOnConflictUpdate(
            RoutinesLocalCompanion.insert(
              id: row['id'] as String,
              userId: row['user_id'] as String,
              title: Value((row['title'] as String?) ?? 'My Routine'),
              isActive: Value((row['is_active'] as bool?) ?? true),
              createdAt: _parseDate(row['created_at']) ?? DateTime.now(),
              updatedAt: _parseDate(row['updated_at']) ?? DateTime.now(),
              syncStatus: const Value(SyncStatuses.synced),
              lastSyncedAt: Value(DateTime.now()),
            ),
          );

      final routineId = row['id'] as String;
      final days = await _supabase
          .from('routine_days')
          .select()
          .eq('routine_id', routineId)
          .order('sequence_order');

      for (final dayItem in days as List) {
        final dayRow = dayItem as Map<String, dynamic>;
        await _database
            .into(_database.routineDaysLocal)
            .insertOnConflictUpdate(
              RoutineDaysLocalCompanion.insert(
                id: dayRow['id'] as String,
                routineId: dayRow['routine_id'] as String,
                weekdayKey: Value(
                  (dayRow['weekday_key'] as String?) ?? 'monday',
                ),
                title: dayRow['title'] as String,
                sequenceOrder: Value(
                  (dayRow['sequence_order'] as num?)?.toInt() ?? 0,
                ),
                createdAt: _parseDate(dayRow['created_at']) ?? DateTime.now(),
                updatedAt: _parseDate(dayRow['updated_at']) ?? DateTime.now(),
                syncStatus: const Value(SyncStatuses.synced),
                lastSyncedAt: Value(DateTime.now()),
              ),
            );

        final dayId = dayRow['id'] as String;
        final exercises = await _supabase
            .from('routine_day_exercises')
            .select()
            .eq('routine_day_id', dayId)
            .order('sequence_order');

        for (final exerciseItem in exercises as List) {
          final exerciseRow = exerciseItem as Map<String, dynamic>;
          await _database
              .into(_database.routineDayExercisesLocal)
              .insertOnConflictUpdate(
                RoutineDayExercisesLocalCompanion.insert(
                  id: exerciseRow['id'] as String,
                  routineDayId: exerciseRow['routine_day_id'] as String,
                  exerciseId: Value(exerciseRow['exercise_id'] as String?),
                  exerciseName: exerciseRow['exercise_name'] as String,
                  targetSets: Value(
                    (exerciseRow['target_sets'] as num?)?.toInt() ?? 0,
                  ),
                  targetReps: Value(
                    (exerciseRow['target_reps'] as String?) ?? '',
                  ),
                  targetWeightKg: Value(
                    (exerciseRow['target_weight_kg'] as num?)?.toDouble(),
                  ),
                  restSeconds: Value(
                    (exerciseRow['rest_seconds'] as num?)?.toInt(),
                  ),
                  sequenceOrder: Value(
                    (exerciseRow['sequence_order'] as num?)?.toInt() ?? 0,
                  ),
                  createdAt:
                      _parseDate(exerciseRow['created_at']) ?? DateTime.now(),
                  updatedAt:
                      _parseDate(exerciseRow['updated_at']) ?? DateTime.now(),
                  syncStatus: const Value(SyncStatuses.synced),
                  lastSyncedAt: Value(DateTime.now()),
                ),
              );
        }
      }
    }
  }

  Future<void> _pullWorkoutSessions(String userId) async {
    final sessions = await _supabase
        .from('workout_sessions')
        .select()
        .eq('user_id', userId)
        .order('started_at', ascending: false);

    final remoteSessionIds = <String>{};
    final remoteSessionExerciseIds = <String>{};
    final remoteWorkoutSetIds = <String>{};

    for (final item in sessions as List) {
      final row = item as Map<String, dynamic>;
      final sessionId = row['id'] as String;
      remoteSessionIds.add(sessionId);
      final localSession = await (_database.select(
        _database.workoutSessionsLocal,
      )..where((tbl) => tbl.id.equals(sessionId))).getSingleOrNull();

      if (_canApplyRemoteRow(localSession?.syncStatus)) {
        await _database
            .into(_database.workoutSessionsLocal)
            .insertOnConflictUpdate(
              WorkoutSessionsLocalCompanion.insert(
                id: sessionId,
                userId: row['user_id'] as String,
                name: row['name'] as String,
                routineDayId: Value(row['routine_day_id'] as String?),
                startedAt: _parseDate(row['started_at']) ?? DateTime.now(),
                completedAt: Value(_parseDate(row['completed_at'])),
                notes: Value(row['notes'] as String?),
                createdAt: _parseDate(row['created_at']) ?? DateTime.now(),
                updatedAt: _parseDate(row['updated_at']) ?? DateTime.now(),
                syncStatus: const Value(SyncStatuses.synced),
                lastSyncedAt: Value(DateTime.now()),
              ),
            );
      }

      final sessionExercises = await _supabase
          .from('workout_session_exercises')
          .select()
          .eq('session_id', sessionId)
          .order('sequence_order');

      for (final exerciseItem in sessionExercises as List) {
        final exerciseRow = exerciseItem as Map<String, dynamic>;
        final sessionExerciseId = exerciseRow['id'] as String;
        remoteSessionExerciseIds.add(sessionExerciseId);
        final localSessionExercise = await (_database.select(
          _database.workoutSessionExercisesLocal,
        )..where((tbl) => tbl.id.equals(sessionExerciseId))).getSingleOrNull();

        if (_canApplyRemoteRow(localSessionExercise?.syncStatus)) {
          await _database
              .into(_database.workoutSessionExercisesLocal)
              .insertOnConflictUpdate(
                WorkoutSessionExercisesLocalCompanion.insert(
                  id: sessionExerciseId,
                  sessionId: exerciseRow['session_id'] as String,
                  exerciseId: Value(exerciseRow['exercise_id'] as String?),
                  sourceRoutineDayExerciseId: Value(
                    exerciseRow['source_routine_day_exercise_id'] as String?,
                  ),
                  exerciseName: exerciseRow['exercise_name'] as String,
                  targetSets: Value(
                    (exerciseRow['target_sets'] as num?)?.toInt() ?? 0,
                  ),
                  targetReps: Value(
                    (exerciseRow['target_reps'] as String?) ?? '',
                  ),
                  targetWeightKg: Value(
                    (exerciseRow['target_weight_kg'] as num?)?.toDouble(),
                  ),
                  restSeconds: Value(
                    (exerciseRow['rest_seconds'] as num?)?.toInt(),
                  ),
                  notes: Value(exerciseRow['notes'] as String?),
                  sequenceOrder: Value(
                    (exerciseRow['sequence_order'] as num?)?.toInt() ?? 0,
                  ),
                  createdAt:
                      _parseDate(exerciseRow['created_at']) ?? DateTime.now(),
                  updatedAt:
                      _parseDate(exerciseRow['updated_at']) ?? DateTime.now(),
                  syncStatus: const Value(SyncStatuses.synced),
                  lastSyncedAt: Value(DateTime.now()),
                ),
              );
        }

        final sets = await _supabase
            .from('workout_sets')
            .select()
            .eq('session_exercise_id', sessionExerciseId)
            .order('sequence_order');

        for (final setItem in sets as List) {
          final setRow = setItem as Map<String, dynamic>;
          final setId = setRow['id'] as String;
          remoteWorkoutSetIds.add(setId);
          final localSet = await (_database.select(
            _database.workoutSetsLocal,
          )..where((tbl) => tbl.id.equals(setId))).getSingleOrNull();

          if (_canApplyRemoteRow(localSet?.syncStatus)) {
            await _database
                .into(_database.workoutSetsLocal)
                .insertOnConflictUpdate(
                  WorkoutSetsLocalCompanion.insert(
                    id: setId,
                    sessionExerciseId: setRow['session_exercise_id'] as String,
                    weight: Value((setRow['weight'] as num?)?.toDouble() ?? 0),
                    reps: Value((setRow['reps'] as num?)?.toInt() ?? 0),
                    isCompleted: Value(
                      (setRow['is_completed'] as bool?) ?? false,
                    ),
                    sequenceOrder: Value(
                      (setRow['sequence_order'] as num?)?.toInt() ?? 0,
                    ),
                    createdAt:
                        _parseDate(setRow['created_at']) ?? DateTime.now(),
                    updatedAt:
                        _parseDate(setRow['updated_at']) ?? DateTime.now(),
                    syncStatus: const Value(SyncStatuses.synced),
                    lastSyncedAt: Value(DateTime.now()),
                  ),
                );
          }
        }
      }
    }

    await _reconcileMissingRemoteWorkoutData(
      userId: userId,
      remoteSessionIds: remoteSessionIds,
      remoteSessionExerciseIds: remoteSessionExerciseIds,
      remoteWorkoutSetIds: remoteWorkoutSetIds,
    );
  }

  Future<void> _pushProfiles(String userId) async {
    final rows =
        await (_database.select(_database.profilesLocal)..where(
              (tbl) => _isPending(tbl.syncStatus) & tbl.id.equals(userId),
            ))
            .get();

    for (final row in rows) {
      await _supabase.from('profiles').upsert({
        'id': row.id,
        'display_name': row.displayName,
        'avatar_url': row.avatarUrl,
        'weight_unit': row.weightUnit,
        'membership_label': row.membershipLabel,
        'created_at': row.createdAt.toIso8601String(),
        'updated_at': row.updatedAt.toIso8601String(),
      });

      await _markProfileSynced(row.id);
    }
  }

  Future<void> _pushExercises(String userId) async {
    final rows =
        await (_database.select(_database.exercisesLocal)..where(
              (tbl) =>
                  _isPending(tbl.syncStatus) &
                  tbl.deletedAt.isNull() &
                  tbl.createdBy.equals(userId),
            ))
            .get();

    for (final row in rows) {
      await _supabase.from('exercises').upsert({
        'id': row.id,
        'created_by': row.createdBy,
        'name': row.name,
        'category': normalizeExerciseCategory(row.category),
        'description': row.description,
        'created_at': row.createdAt.toIso8601String(),
        'updated_at': row.updatedAt.toIso8601String(),
      });

      await _markExerciseSynced(row.id);
    }
  }

  Future<void> _pushRoutines(String userId) async {
    final rows =
        await (_database.select(_database.routinesLocal)..where(
              (tbl) =>
                  _isPending(tbl.syncStatus) &
                  tbl.deletedAt.isNull() &
                  tbl.userId.equals(userId),
            ))
            .get();

    for (final row in rows) {
      await _supabase.from('routines').upsert({
        'id': row.id,
        'user_id': row.userId,
        'title': row.title,
        'is_active': row.isActive,
        'created_at': row.createdAt.toIso8601String(),
        'updated_at': row.updatedAt.toIso8601String(),
      });

      await _markRoutineSynced(row.id);
    }
  }

  Future<void> _pushRoutineDays() async {
    final rows =
        await (_database.select(_database.routineDaysLocal)..where(
              (tbl) => _isPending(tbl.syncStatus) & tbl.deletedAt.isNull(),
            ))
            .get();

    for (final row in rows) {
      await _supabase.from('routine_days').upsert({
        'id': row.id,
        'routine_id': row.routineId,
        'weekday_key': _normalizeWeekdayForSync(row.weekdayKey),
        'title': row.title,
        'sequence_order': row.sequenceOrder,
        'created_at': row.createdAt.toIso8601String(),
        'updated_at': row.updatedAt.toIso8601String(),
      });

      await _markRoutineDaySynced(row.id);
    }
  }

  Future<void> _pushRoutineDayExercises(String userId) async {
    final rows =
        await (_database.select(_database.routineDayExercisesLocal)..where(
              (tbl) => _isPending(tbl.syncStatus) & tbl.deletedAt.isNull(),
            ))
            .get();

    for (final row in rows) {
      final exerciseId = row.exerciseId;
      if (exerciseId != null) {
        final exercise = await (_database.select(
          _database.exercisesLocal,
        )..where((tbl) => tbl.id.equals(exerciseId))).getSingleOrNull();
        if (exercise != null && exercise.syncStatus != SyncStatuses.synced) {
          await _pushExercises(userId);
        }
      }

      await _supabase.from('routine_day_exercises').upsert({
        'id': row.id,
        'routine_day_id': row.routineDayId,
        'exercise_id': row.exerciseId,
        'exercise_name': row.exerciseName,
        'target_sets': row.targetSets,
        'target_reps': row.targetReps,
        'target_weight_kg': row.targetWeightKg,
        'rest_seconds': row.restSeconds,
        'sequence_order': row.sequenceOrder,
        'created_at': row.createdAt.toIso8601String(),
        'updated_at': row.updatedAt.toIso8601String(),
      });

      await _markRoutineDayExerciseSynced(row.id);
    }
  }

  Future<void> _pushWorkoutSessions(String userId) async {
    final rows =
        await (_database.select(_database.workoutSessionsLocal)..where(
              (tbl) =>
                  _isPending(tbl.syncStatus) &
                  tbl.deletedAt.isNull() &
                  tbl.userId.equals(userId),
            ))
            .get();

    for (final row in rows) {
      await _supabase.from('workout_sessions').upsert({
        'id': row.id,
        'user_id': row.userId,
        'routine_day_id': row.routineDayId,
        'name': row.name,
        'started_at': row.startedAt.toIso8601String(),
        'completed_at': row.completedAt?.toIso8601String(),
        'notes': row.notes,
        'created_at': row.createdAt.toIso8601String(),
        'updated_at': row.updatedAt.toIso8601String(),
      });

      await _markWorkoutSessionSynced(row.id);
    }
  }

  Future<void> _pushWorkoutSessionExercises(String userId) async {
    final rows =
        await (_database.select(_database.workoutSessionExercisesLocal)..where(
              (tbl) => _isPending(tbl.syncStatus) & tbl.deletedAt.isNull(),
            ))
            .get();

    for (final row in rows) {
      if (row.exerciseId != null) {
        final exercise = await (_database.select(
          _database.exercisesLocal,
        )..where((tbl) => tbl.id.equals(row.exerciseId!))).getSingleOrNull();
        if (exercise != null && exercise.syncStatus != SyncStatuses.synced) {
          await _pushExercises(userId);
        }
      }

      await _supabase.from('workout_session_exercises').upsert({
        'id': row.id,
        'session_id': row.sessionId,
        'exercise_id': row.exerciseId,
        'source_routine_day_exercise_id': row.sourceRoutineDayExerciseId,
        'exercise_name': row.exerciseName,
        'target_sets': row.targetSets,
        'target_reps': row.targetReps,
        'target_weight_kg': row.targetWeightKg,
        'rest_seconds': row.restSeconds,
        'notes': row.notes,
        'sequence_order': row.sequenceOrder,
        'created_at': row.createdAt.toIso8601String(),
        'updated_at': row.updatedAt.toIso8601String(),
      });

      await _markWorkoutSessionExerciseSynced(row.id);
    }
  }

  Future<void> _pushWorkoutSets() async {
    final rows =
        await (_database.select(_database.workoutSetsLocal)..where(
              (tbl) => _isPending(tbl.syncStatus) & tbl.deletedAt.isNull(),
            ))
            .get();

    for (final row in rows) {
      await _supabase.from('workout_sets').upsert({
        'id': row.id,
        'session_exercise_id': row.sessionExerciseId,
        'weight': row.weight,
        'reps': row.reps,
        'is_completed': row.isCompleted,
        'sequence_order': row.sequenceOrder,
        'created_at': row.createdAt.toIso8601String(),
        'updated_at': row.updatedAt.toIso8601String(),
      });

      await _markWorkoutSetSynced(row.id);
    }
  }

  Future<void> _deleteWorkoutSets() async {
    final rows = await _pendingDeleted(_database.workoutSetsLocal).get();
    for (final row in rows) {
      await _supabase.from('workout_sets').delete().eq('id', row.id);
      await (_database.delete(
        _database.workoutSetsLocal,
      )..where((tbl) => tbl.id.equals(row.id))).go();
    }
  }

  Future<void> _deleteWorkoutSessionExercises() async {
    final rows = await _pendingDeleted(
      _database.workoutSessionExercisesLocal,
    ).get();
    for (final row in rows) {
      await _supabase
          .from('workout_session_exercises')
          .delete()
          .eq('id', row.id);
      await (_database.delete(
        _database.workoutSessionExercisesLocal,
      )..where((tbl) => tbl.id.equals(row.id))).go();
    }
  }

  Future<void> _deleteWorkoutSessions() async {
    final rows = await _pendingDeleted(_database.workoutSessionsLocal).get();
    for (final row in rows) {
      await _supabase.from('workout_sessions').delete().eq('id', row.id);
      await (_database.delete(
        _database.workoutSessionsLocal,
      )..where((tbl) => tbl.id.equals(row.id))).go();
    }
  }

  Future<void> _deleteRoutineDayExercises() async {
    final rows = await _pendingDeleted(
      _database.routineDayExercisesLocal,
    ).get();
    for (final row in rows) {
      await _supabase.from('routine_day_exercises').delete().eq('id', row.id);
      await (_database.delete(
        _database.routineDayExercisesLocal,
      )..where((tbl) => tbl.id.equals(row.id))).go();
    }
  }

  Future<void> _deleteRoutineDays() async {
    final rows = await _pendingDeleted(_database.routineDaysLocal).get();
    for (final row in rows) {
      await _supabase.from('routine_days').delete().eq('id', row.id);
      await (_database.delete(
        _database.routineDaysLocal,
      )..where((tbl) => tbl.id.equals(row.id))).go();
    }
  }

  Future<void> _deleteRoutines() async {
    final rows = await _pendingDeleted(_database.routinesLocal).get();
    for (final row in rows) {
      await _supabase.from('routines').delete().eq('id', row.id);
      await (_database.delete(
        _database.routinesLocal,
      )..where((tbl) => tbl.id.equals(row.id))).go();
    }
  }

  Future<void> _deleteExercises() async {
    final userId = _userId;
    if (userId == null) {
      return;
    }

    final rows =
        await (_database.select(_database.exercisesLocal)..where(
              (tbl) =>
                  tbl.syncStatus.equals(SyncStatuses.pendingDelete) &
                  tbl.createdBy.equals(userId),
            ))
            .get();
    for (final row in rows) {
      await _supabase.from('exercises').delete().eq('id', row.id);
      await (_database.delete(
        _database.exercisesLocal,
      )..where((tbl) => tbl.id.equals(row.id))).go();
    }
  }

  Expression<bool> _isPending(TextColumn column) {
    return column.equals(SyncStatuses.pendingCreate) |
        column.equals(SyncStatuses.pendingUpdate);
  }

  SimpleSelectStatement<T, D> _pendingDeleted<T extends Table, D>(
    TableInfo<T, D> table,
  ) {
    return _database.select(table)..where(
      (tbl) => (tbl as dynamic).syncStatus.equals(SyncStatuses.pendingDelete),
    );
  }

  Future<void> _markProfileSynced(String id) => _markSynced(
    _database.profilesLocal,
    _database.profilesLocal.id.equals(id),
    ProfilesLocalCompanion(
      syncStatus: const Value(SyncStatuses.synced),
      lastSyncedAt: Value(DateTime.now()),
    ),
  );

  Future<void> _markExerciseSynced(String id) => _markSynced(
    _database.exercisesLocal,
    _database.exercisesLocal.id.equals(id),
    ExercisesLocalCompanion(
      syncStatus: const Value(SyncStatuses.synced),
      lastSyncedAt: Value(DateTime.now()),
    ),
  );

  Future<void> _markRoutineSynced(String id) => _markSynced(
    _database.routinesLocal,
    _database.routinesLocal.id.equals(id),
    RoutinesLocalCompanion(
      syncStatus: const Value(SyncStatuses.synced),
      lastSyncedAt: Value(DateTime.now()),
    ),
  );

  Future<void> _markRoutineDaySynced(String id) => _markSynced(
    _database.routineDaysLocal,
    _database.routineDaysLocal.id.equals(id),
    RoutineDaysLocalCompanion(
      syncStatus: const Value(SyncStatuses.synced),
      lastSyncedAt: Value(DateTime.now()),
    ),
  );

  Future<void> _markRoutineDayExerciseSynced(String id) => _markSynced(
    _database.routineDayExercisesLocal,
    _database.routineDayExercisesLocal.id.equals(id),
    RoutineDayExercisesLocalCompanion(
      syncStatus: const Value(SyncStatuses.synced),
      lastSyncedAt: Value(DateTime.now()),
    ),
  );

  Future<void> _markWorkoutSessionSynced(String id) => _markSynced(
    _database.workoutSessionsLocal,
    _database.workoutSessionsLocal.id.equals(id),
    WorkoutSessionsLocalCompanion(
      syncStatus: const Value(SyncStatuses.synced),
      lastSyncedAt: Value(DateTime.now()),
    ),
  );

  Future<void> _markWorkoutSessionExerciseSynced(String id) => _markSynced(
    _database.workoutSessionExercisesLocal,
    _database.workoutSessionExercisesLocal.id.equals(id),
    WorkoutSessionExercisesLocalCompanion(
      syncStatus: const Value(SyncStatuses.synced),
      lastSyncedAt: Value(DateTime.now()),
    ),
  );

  Future<void> _markWorkoutSetSynced(String id) => _markSynced(
    _database.workoutSetsLocal,
    _database.workoutSetsLocal.id.equals(id),
    WorkoutSetsLocalCompanion(
      syncStatus: const Value(SyncStatuses.synced),
      lastSyncedAt: Value(DateTime.now()),
    ),
  );

  Future<void> _markSynced<T extends Table, D>(
    TableInfo<T, D> table,
    Expression<bool> predicate,
    Insertable<D> companion,
  ) async {
    await (_database.update(table)..where((_) => predicate)).write(companion);
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is DateTime) {
      return value;
    }
    return DateTime.tryParse(value as String);
  }

  String _normalizeWeekdayForSync(String rawWeekday) {
    final normalized = rawWeekday.trim().toLowerCase();
    if (!orderedRoutineWeekdayKeys.contains(normalized)) {
      return 'monday';
    }
    return normalized;
  }

  bool _canApplyRemoteRow(String? syncStatus) {
    return syncStatus == null || syncStatus == SyncStatuses.synced;
  }

  bool _shouldPreserveLocalPendingCreate(String syncStatus) {
    return syncStatus == SyncStatuses.pendingCreate;
  }

  Future<void> _reconcileMissingRemoteWorkoutData({
    required String userId,
    required Set<String> remoteSessionIds,
    required Set<String> remoteSessionExerciseIds,
    required Set<String> remoteWorkoutSetIds,
  }) async {
    final localSessions =
        await (_database.select(_database.workoutSessionsLocal)..where(
              (tbl) => tbl.userId.equals(userId) & tbl.deletedAt.isNull(),
            ))
            .get();

    for (final localSession in localSessions) {
      if (remoteSessionIds.contains(localSession.id) ||
          _shouldPreserveLocalPendingCreate(localSession.syncStatus)) {
        continue;
      }
      await _hardDeleteWorkoutSessionTree(localSession.id);
    }

    final localSessionExercises =
        await (_database.select(_database.workoutSessionExercisesLocal)..where(
              (tbl) => tbl.deletedAt.isNull(),
            ))
            .get();

    for (final localSessionExercise in localSessionExercises) {
      final parentSession = await (_database.select(
        _database.workoutSessionsLocal,
      )..where((tbl) => tbl.id.equals(localSessionExercise.sessionId))).getSingleOrNull();
      if (parentSession == null || parentSession.userId != userId) {
        continue;
      }
      if (remoteSessionExerciseIds.contains(localSessionExercise.id) ||
          _shouldPreserveLocalPendingCreate(localSessionExercise.syncStatus)) {
        continue;
      }
      await _hardDeleteWorkoutSessionExerciseTree(localSessionExercise.id);
    }

    final localSets =
        await (_database.select(_database.workoutSetsLocal)..where(
              (tbl) => tbl.deletedAt.isNull(),
            ))
            .get();

    for (final localSet in localSets) {
      final sessionExercise = await (_database.select(
        _database.workoutSessionExercisesLocal,
      )..where((tbl) => tbl.id.equals(localSet.sessionExerciseId))).getSingleOrNull();
      if (sessionExercise == null) {
        await (_database.delete(
          _database.workoutSetsLocal,
        )..where((tbl) => tbl.id.equals(localSet.id))).go();
        continue;
      }

      final parentSession = await (_database.select(
        _database.workoutSessionsLocal,
      )..where((tbl) => tbl.id.equals(sessionExercise.sessionId))).getSingleOrNull();
      if (parentSession == null || parentSession.userId != userId) {
        continue;
      }
      if (remoteWorkoutSetIds.contains(localSet.id) ||
          _shouldPreserveLocalPendingCreate(localSet.syncStatus)) {
        continue;
      }
      await (_database.delete(
        _database.workoutSetsLocal,
      )..where((tbl) => tbl.id.equals(localSet.id))).go();
    }
  }

  Future<void> _hardDeleteWorkoutSessionTree(String sessionId) async {
    final sessionExerciseRows =
        await (_database.select(_database.workoutSessionExercisesLocal)..where(
              (tbl) => tbl.sessionId.equals(sessionId),
            ))
            .get();

    for (final sessionExercise in sessionExerciseRows) {
      await _hardDeleteWorkoutSessionExerciseTree(sessionExercise.id);
    }

    await (_database.delete(
      _database.workoutSessionsLocal,
    )..where((tbl) => tbl.id.equals(sessionId))).go();
  }

  Future<void> _hardDeleteWorkoutSessionExerciseTree(
    String sessionExerciseId,
  ) async {
    await (_database.delete(
      _database.workoutSetsLocal,
    )..where((tbl) => tbl.sessionExerciseId.equals(sessionExerciseId))).go();

    await (_database.delete(
      _database.workoutSessionExercisesLocal,
    )..where((tbl) => tbl.id.equals(sessionExerciseId))).go();
  }
}
