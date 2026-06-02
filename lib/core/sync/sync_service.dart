import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../local/app_database.dart';
import 'sync_queue.dart';
import '../../features/routines/domain/routine_weekdays.dart';
import '../../features/workout/domain/exercise_catalog.dart';

class SyncService {
  SyncService(this._database, this._supabase);

  final AppDatabase _database;
  final SupabaseClient _supabase;
  final Uuid _uuid = const Uuid();

  String? get _userId => _supabase.auth.currentUser?.id;

  Future<void> syncNow() async {
    final userId = _userId;
    if (userId == null) {
      return;
    }

    try {
      await pushLocalToRemote(userId);
      await pullRemoteToLocal(userId);
    } catch (error, stackTrace) {
      if (isRecoverableSchemaError(error)) {
        debugPrint(
          'SyncService: running without cloud backup until the Supabase backup schema is available: $error',
        );
        return;
      }

      debugPrint('SyncService.syncNow failed: $error');
      debugPrintStack(stackTrace: stackTrace);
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
    await _restoreProfile(userId);
    await _restoreCustomExercises(userId);
    await _restoreRoutineSnapshot(userId);
    await _restoreWorkoutArchives(userId);
  }

  Future<void> pushLocalToRemote(String userId) async {
    await _processQueue(userId);
  }

  Future<void> _processQueue(String userId) async {
    final rows =
        await (_database.select(_database.syncQueueLocal)
              ..where(
                (tbl) =>
                    tbl.nextRetryAt.isNull() |
                    tbl.nextRetryAt.isSmallerOrEqualValue(DateTime.now()),
              )
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.createdAt)]))
            .get();

    for (final row in rows) {
      try {
        switch (row.operation) {
          case SyncOperations.uploadProfile:
            await _uploadProfile(userId);
          case SyncOperations.uploadRoutineSnapshot:
            await _uploadRoutineSnapshot(userId);
          case SyncOperations.uploadCustomExercise:
            await _uploadCustomExercise(userId, row.entityId);
          case SyncOperations.deleteCustomExercise:
            await _deleteCustomExercise(userId, row.entityId, row.payload);
          case SyncOperations.uploadCompletedWorkout:
            await _uploadCompletedWorkout(userId, row.entityId);
          case SyncOperations.deleteCompletedWorkout:
            await _deleteCompletedWorkout(userId, row.entityId);
        }

        await (_database.delete(
          _database.syncQueueLocal,
        )..where((tbl) => tbl.id.equals(row.id))).go();
      } catch (error) {
        await _recordQueueFailure(row, error.toString());
        if (isRecoverableSchemaError(error)) {
          rethrow;
        }
      }
    }
  }

  Future<void> _uploadProfile(String userId) async {
    final row =
        await (_database.select(_database.profilesLocal)
              ..where((tbl) => tbl.id.equals(userId) & tbl.deletedAt.isNull()))
            .getSingleOrNull();
    if (row == null) {
      return;
    }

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

  Future<void> _uploadRoutineSnapshot(String userId) async {
    final routineRow =
        await (_database.select(_database.routinesLocal)..where(
              (tbl) =>
                  tbl.userId.equals(userId) &
                  tbl.isActive.equals(true) &
                  tbl.deletedAt.isNull(),
            ))
            .getSingleOrNull();

    final version = await _nextRoutineVersion();
    final payload = await _buildRoutineSnapshotPayload(routineRow?.id);

    await _supabase.from('routine_snapshots').upsert({
      'user_id': userId,
      'payload': payload,
      'version': version,
      'updated_at': DateTime.now().toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> _uploadCustomExercise(String userId, String exerciseId) async {
    final row =
        await (_database.select(_database.exercisesLocal)..where(
              (tbl) =>
                  tbl.id.equals(exerciseId) &
                  tbl.createdBy.equals(userId) &
                  tbl.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (row == null) {
      return;
    }

    await _supabase.from('custom_exercises').upsert({
      'id': row.id,
      'user_id': userId,
      'name': row.name,
      'category': normalizeExerciseCategory(row.category),
      'description': row.description,
      'deleted_at': null,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
    });

    await _markExerciseSynced(row.id);
  }

  Future<void> _deleteCustomExercise(
    String userId,
    String exerciseId,
    String? payload,
  ) async {
    final deletedAt = payload == null
        ? DateTime.now()
        : (DateTime.tryParse(
                (jsonDecode(payload) as Map<String, dynamic>)['deleted_at']
                        as String? ??
                    '',
              ) ??
              DateTime.now());

    await _supabase
        .from('custom_exercises')
        .update({
          'deleted_at': deletedAt.toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', exerciseId)
        .eq('user_id', userId);

    await (_database.delete(
      _database.exercisesLocal,
    )..where((tbl) => tbl.id.equals(exerciseId))).go();
  }

  Future<void> _uploadCompletedWorkout(String userId, String sessionId) async {
    final sessionRow =
        await (_database.select(_database.workoutSessionsLocal)..where(
              (tbl) =>
                  tbl.id.equals(sessionId) &
                  tbl.userId.equals(userId) &
                  tbl.completedAt.isNotNull() &
                  tbl.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (sessionRow == null) {
      return;
    }

    final payload = await _buildWorkoutArchivePayload(sessionId);
    final summary = <String, dynamic>{
      'exercise_count': (payload['exercises'] as List<dynamic>).length,
      'set_count': (payload['sets'] as List<dynamic>).length,
    };

    await _supabase.from('workout_session_archives').upsert({
      'session_id': sessionRow.id,
      'user_id': userId,
      'workout_name': sessionRow.name,
      'completed_at': sessionRow.completedAt!.toIso8601String(),
      'summary': summary,
      'payload': payload,
      'device_id': await _getOrCreateDeviceId(),
      'created_at': sessionRow.createdAt.toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });

    await _markWorkoutSessionSynced(sessionRow.id);
  }

  Future<void> _deleteCompletedWorkout(String userId, String sessionId) async {
    await _supabase
        .from('workout_session_archives')
        .delete()
        .eq('session_id', sessionId)
        .eq('user_id', userId);
  }

  Future<void> _restoreProfile(String userId) async {
    final response = await _supabase
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (response == null) {
      return;
    }

    final local = await (_database.select(
      _database.profilesLocal,
    )..where((tbl) => tbl.id.equals(userId))).getSingleOrNull();

    if (local != null && local.syncStatus != SyncStatuses.synced) {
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

  Future<void> _restoreCustomExercises(String userId) async {
    final response = await _supabase
        .from('custom_exercises')
        .select()
        .eq('user_id', userId);

    final remoteIds = <String>{};
    for (final item in response as List) {
      final row = item as Map<String, dynamic>;
      final id = row['id'] as String;
      remoteIds.add(id);

      final deletedAt = _parseDate(row['deleted_at']);
      if (deletedAt != null) {
        await (_database.delete(
          _database.exercisesLocal,
        )..where((tbl) => tbl.id.equals(id))).go();
        continue;
      }

      await _database
          .into(_database.exercisesLocal)
          .insertOnConflictUpdate(
            ExercisesLocalCompanion.insert(
              id: id,
              createdBy: Value(userId),
              name: row['name'] as String,
              category: Value(
                normalizeExerciseCategory(row['category'] as String?),
              ),
              description: Value(row['description'] as String?),
              isSystem: const Value(false),
              createdAt: _parseDate(row['created_at']) ?? DateTime.now(),
              updatedAt: _parseDate(row['updated_at']) ?? DateTime.now(),
              syncStatus: const Value(SyncStatuses.synced),
              lastSyncedAt: Value(DateTime.now()),
            ),
          );
    }

    final localCustomExercises =
        await (_database.select(_database.exercisesLocal)..where(
              (tbl) =>
                  tbl.createdBy.equals(userId) &
                  tbl.deletedAt.isNull() &
                  tbl.syncStatus.equals(SyncStatuses.synced),
            ))
            .get();

    for (final exercise in localCustomExercises) {
      if (!remoteIds.contains(exercise.id)) {
        await (_database.delete(
          _database.exercisesLocal,
        )..where((tbl) => tbl.id.equals(exercise.id))).go();
      }
    }
  }

  Future<void> _restoreRoutineSnapshot(String userId) async {
    final hasPendingLocalSnapshot =
        await (_database.select(_database.syncQueueLocal)..where(
              (tbl) =>
                  tbl.operation.equals(SyncOperations.uploadRoutineSnapshot),
            ))
            .getSingleOrNull();
    if (hasPendingLocalSnapshot != null) {
      return;
    }

    final localDayCount = await _countRows(
      _database.routineDaysLocal,
      (tbl) => (tbl as RoutineDaysLocal).deletedAt.isNull(),
    );
    final localExerciseCount = await _countRows(
      _database.routineDayExercisesLocal,
      (tbl) => (tbl as RoutineDayExercisesLocal).deletedAt.isNull(),
    );
    if (localDayCount > 0 || localExerciseCount > 0) {
      return;
    }

    final response = await _supabase
        .from('routine_snapshots')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    if (response == null) {
      return;
    }

    final payload = response['payload'] as Map<String, dynamic>?;
    if (payload == null) {
      return;
    }

    await _database.transaction(() async {
      await _database.delete(_database.routineDayExercisesLocal).go();
      await _database.delete(_database.routineDaysLocal).go();
      await _database.delete(_database.routinesLocal).go();

      final routineMap =
          (payload['routine'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      final routineId = (routineMap['id'] as String?) ?? _uuid.v4();
      await _database
          .into(_database.routinesLocal)
          .insert(
            RoutinesLocalCompanion.insert(
              id: routineId,
              userId: userId,
              title: Value((routineMap['title'] as String?) ?? 'My Routine'),
              isActive: const Value(true),
              createdAt: _parseDate(routineMap['created_at']) ?? DateTime.now(),
              updatedAt: _parseDate(response['updated_at']) ?? DateTime.now(),
              syncStatus: const Value(SyncStatuses.synced),
              lastSyncedAt: Value(DateTime.now()),
            ),
          );

      final days = (routineMap['days'] as List<dynamic>? ?? const []);
      for (final item in days) {
        final day = item as Map<String, dynamic>;
        final dayId = (day['id'] as String?) ?? _uuid.v4();
        await _database
            .into(_database.routineDaysLocal)
            .insert(
              RoutineDaysLocalCompanion.insert(
                id: dayId,
                routineId: routineId,
                weekdayKey: Value(
                  _normalizeWeekdayForSync(
                    day['weekday_key'] as String? ?? 'monday',
                  ),
                ),
                title: day['title'] as String? ?? 'Workout',
                reminderEnabled: Value(
                  (day['reminder_enabled'] as bool?) ?? false,
                ),
                reminderHour: Value((day['reminder_hour'] as num?)?.toInt()),
                reminderMinute: Value(
                  (day['reminder_minute'] as num?)?.toInt(),
                ),
                sequenceOrder: Value(
                  (day['sequence_order'] as num?)?.toInt() ?? 0,
                ),
                createdAt: _parseDate(day['created_at']) ?? DateTime.now(),
                updatedAt: _parseDate(day['updated_at']) ?? DateTime.now(),
                syncStatus: const Value(SyncStatuses.synced),
                lastSyncedAt: Value(DateTime.now()),
              ),
            );

        final exercises = (day['exercises'] as List<dynamic>? ?? const []);
        for (final exerciseItem in exercises) {
          final exercise = exerciseItem as Map<String, dynamic>;
          await _database
              .into(_database.routineDayExercisesLocal)
              .insert(
                RoutineDayExercisesLocalCompanion.insert(
                  id: (exercise['id'] as String?) ?? _uuid.v4(),
                  routineDayId: dayId,
                  exerciseId: Value(exercise['exercise_id'] as String?),
                  exerciseName: exercise['name'] as String? ?? 'Exercise',
                  targetSets: Value((exercise['sets'] as num?)?.toInt() ?? 0),
                  targetReps: const Value(''),
                  targetWeightKg: Value(
                    (exercise['weight_kg'] as num?)?.toDouble(),
                  ),
                  restSeconds: Value(
                    (exercise['rest_seconds'] as num?)?.toInt(),
                  ),
                  sequenceOrder: Value(
                    (exercise['sequence_order'] as num?)?.toInt() ?? 0,
                  ),
                  createdAt:
                      _parseDate(exercise['created_at']) ?? DateTime.now(),
                  updatedAt:
                      _parseDate(exercise['updated_at']) ?? DateTime.now(),
                  syncStatus: const Value(SyncStatuses.synced),
                  lastSyncedAt: Value(DateTime.now()),
                ),
              );
        }
      }
    });
  }

  Future<void> _restoreWorkoutArchives(String userId) async {
    final response = await _supabase
        .from('workout_session_archives')
        .select()
        .eq('user_id', userId)
        .order('completed_at', ascending: false);

    for (final item in response as List) {
      final row = item as Map<String, dynamic>;
      final payload = row['payload'] as Map<String, dynamic>?;
      if (payload == null) {
        continue;
      }

      final session = (payload['session'] as Map<String, dynamic>?) ?? row;
      final sessionId =
          (session['id'] as String?) ?? (row['session_id'] as String);
      final existing = await (_database.select(
        _database.workoutSessionsLocal,
      )..where((tbl) => tbl.id.equals(sessionId))).getSingleOrNull();

      if (existing != null && existing.completedAt == null) {
        continue;
      }

      await _database
          .into(_database.workoutSessionsLocal)
          .insertOnConflictUpdate(
            WorkoutSessionsLocalCompanion.insert(
              id: sessionId,
              userId: userId,
              name: (session['name'] as String?) ?? 'Workout',
              routineDayId: Value(session['routine_day_id'] as String?),
              startedAt: _parseDate(session['started_at']) ?? DateTime.now(),
              activeDurationSeconds: Value(
                (session['active_duration_seconds'] as num?)?.toInt() ?? 0,
              ),
              timerStartedAt: Value(_parseDate(session['timer_started_at'])),
              completedAt: Value(
                _parseDate(session['completed_at']) ??
                    _parseDate(row['completed_at']),
              ),
              notes: Value(session['notes'] as String?),
              createdAt: _parseDate(session['created_at']) ?? DateTime.now(),
              updatedAt: _parseDate(session['updated_at']) ?? DateTime.now(),
              syncStatus: const Value(SyncStatuses.synced),
              lastSyncedAt: Value(DateTime.now()),
            ),
          );

      final exercises = (payload['exercises'] as List<dynamic>? ?? const []);
      for (final exerciseItem in exercises) {
        final exercise = exerciseItem as Map<String, dynamic>;
        final sessionExerciseId = (exercise['id'] as String?) ?? _uuid.v4();
        await _database
            .into(_database.workoutSessionExercisesLocal)
            .insertOnConflictUpdate(
              WorkoutSessionExercisesLocalCompanion.insert(
                id: sessionExerciseId,
                sessionId: sessionId,
                exerciseId: Value(exercise['exercise_id'] as String?),
                sourceRoutineDayExerciseId: Value(
                  exercise['source_routine_day_exercise_id'] as String?,
                ),
                exerciseName:
                    exercise['exercise_name'] as String? ??
                    exercise['name'] as String? ??
                    'Exercise',
                targetSets: Value(
                  (exercise['target_sets'] as num?)?.toInt() ?? 0,
                ),
                targetReps: Value((exercise['target_reps'] as String?) ?? ''),
                targetWeightKg: Value(
                  (exercise['target_weight_kg'] as num?)?.toDouble(),
                ),
                restSeconds: Value((exercise['rest_seconds'] as num?)?.toInt()),
                notes: Value(exercise['notes'] as String?),
                sequenceOrder: Value(
                  (exercise['sequence_order'] as num?)?.toInt() ?? 0,
                ),
                createdAt: _parseDate(exercise['created_at']) ?? DateTime.now(),
                updatedAt: _parseDate(exercise['updated_at']) ?? DateTime.now(),
                syncStatus: const Value(SyncStatuses.synced),
                lastSyncedAt: Value(DateTime.now()),
              ),
            );
      }

      final sets = (payload['sets'] as List<dynamic>? ?? const []);
      for (final setItem in sets) {
        final setRow = setItem as Map<String, dynamic>;
        await _database
            .into(_database.workoutSetsLocal)
            .insertOnConflictUpdate(
              WorkoutSetsLocalCompanion.insert(
                id: (setRow['id'] as String?) ?? _uuid.v4(),
                sessionExerciseId: setRow['session_exercise_id'] as String,
                weight: Value((setRow['weight'] as num?)?.toDouble() ?? 0),
                reps: Value((setRow['reps'] as num?)?.toInt() ?? 0),
                isCompleted: Value((setRow['is_completed'] as bool?) ?? false),
                sequenceOrder: Value(
                  (setRow['sequence_order'] as num?)?.toInt() ?? 0,
                ),
                createdAt: _parseDate(setRow['created_at']) ?? DateTime.now(),
                updatedAt: _parseDate(setRow['updated_at']) ?? DateTime.now(),
                syncStatus: const Value(SyncStatuses.synced),
                lastSyncedAt: Value(DateTime.now()),
              ),
            );
      }
    }
  }

  Future<Map<String, dynamic>> _buildRoutineSnapshotPayload(
    String? routineId,
  ) async {
    if (routineId == null) {
      return {
        'routine': {
          'id': null,
          'title': 'My Routine',
          'days': <Map<String, dynamic>>[],
        },
      };
    }

    final routineRow =
        await (_database.select(_database.routinesLocal)..where(
              (tbl) => tbl.id.equals(routineId) & tbl.deletedAt.isNull(),
            ))
            .getSingle();
    final dayRows =
        await (_database.select(_database.routineDaysLocal)
              ..where(
                (tbl) =>
                    tbl.routineId.equals(routineId) & tbl.deletedAt.isNull(),
              )
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
            .get();

    final days = <Map<String, dynamic>>[];
    for (final day in dayRows) {
      final exerciseRows =
          await (_database.select(_database.routineDayExercisesLocal)
                ..where(
                  (tbl) =>
                      tbl.routineDayId.equals(day.id) & tbl.deletedAt.isNull(),
                )
                ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
              .get();

      days.add({
        'id': day.id,
        'weekday_key': day.weekdayKey,
        'title': day.title,
        'reminder_enabled': day.reminderEnabled,
        'reminder_hour': day.reminderHour,
        'reminder_minute': day.reminderMinute,
        'sequence_order': day.sequenceOrder,
        'created_at': day.createdAt.toIso8601String(),
        'updated_at': day.updatedAt.toIso8601String(),
        'exercises': [
          for (final exercise in exerciseRows)
            {
              'id': exercise.id,
              'exercise_id': exercise.exerciseId,
              'name': exercise.exerciseName,
              'sets': exercise.targetSets,
              'weight_kg': exercise.targetWeightKg,
              'rest_seconds': exercise.restSeconds,
              'sequence_order': exercise.sequenceOrder,
              'created_at': exercise.createdAt.toIso8601String(),
              'updated_at': exercise.updatedAt.toIso8601String(),
            },
        ],
      });
    }

    return {
      'routine': {
        'id': routineRow.id,
        'title': routineRow.title,
        'created_at': routineRow.createdAt.toIso8601String(),
        'updated_at': routineRow.updatedAt.toIso8601String(),
        'days': days,
      },
    };
  }

  Future<Map<String, dynamic>> _buildWorkoutArchivePayload(
    String sessionId,
  ) async {
    final session = await (_database.select(
      _database.workoutSessionsLocal,
    )..where((tbl) => tbl.id.equals(sessionId))).getSingle();
    final exercises =
        await (_database.select(_database.workoutSessionExercisesLocal)
              ..where(
                (tbl) =>
                    tbl.sessionId.equals(sessionId) & tbl.deletedAt.isNull(),
              )
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
            .get();

    final sets = <Map<String, dynamic>>[];
    final encodedExercises = <Map<String, dynamic>>[];

    for (final exercise in exercises) {
      encodedExercises.add({
        'id': exercise.id,
        'exercise_id': exercise.exerciseId,
        'source_routine_day_exercise_id': exercise.sourceRoutineDayExerciseId,
        'exercise_name': exercise.exerciseName,
        'target_sets': exercise.targetSets,
        'target_reps': exercise.targetReps,
        'target_weight_kg': exercise.targetWeightKg,
        'rest_seconds': exercise.restSeconds,
        'notes': exercise.notes,
        'sequence_order': exercise.sequenceOrder,
        'created_at': exercise.createdAt.toIso8601String(),
        'updated_at': exercise.updatedAt.toIso8601String(),
      });

      final exerciseSets =
          await (_database.select(_database.workoutSetsLocal)
                ..where(
                  (tbl) =>
                      tbl.sessionExerciseId.equals(exercise.id) &
                      tbl.deletedAt.isNull(),
                )
                ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
              .get();

      for (final set in exerciseSets) {
        sets.add({
          'id': set.id,
          'session_exercise_id': set.sessionExerciseId,
          'weight': set.weight,
          'reps': set.reps,
          'is_completed': set.isCompleted,
          'sequence_order': set.sequenceOrder,
          'created_at': set.createdAt.toIso8601String(),
          'updated_at': set.updatedAt.toIso8601String(),
        });
      }
    }

    return {
      'session': {
        'id': session.id,
        'user_id': session.userId,
        'name': session.name,
        'routine_day_id': session.routineDayId,
        'started_at': session.startedAt.toIso8601String(),
        'active_duration_seconds': session.activeDurationSeconds,
        'timer_started_at': session.timerStartedAt?.toIso8601String(),
        'completed_at': session.completedAt?.toIso8601String(),
        'notes': session.notes,
        'created_at': session.createdAt.toIso8601String(),
        'updated_at': session.updatedAt.toIso8601String(),
      },
      'exercises': encodedExercises,
      'sets': sets,
    };
  }

  Future<int> _nextRoutineVersion() async {
    final existing =
        await (_database.select(_database.syncStateLocal)..where(
              (tbl) => tbl.key.equals(SyncStateKeys.routineSnapshotVersion),
            ))
            .getSingleOrNull();

    final currentVersion = int.tryParse(existing?.value ?? '') ?? 0;
    final nextVersion = currentVersion + 1;

    await _database
        .into(_database.syncStateLocal)
        .insertOnConflictUpdate(
          SyncStateLocalCompanion.insert(
            key: SyncStateKeys.routineSnapshotVersion,
            value: Value('$nextVersion'),
            updatedAt: DateTime.now(),
          ),
        );

    return nextVersion;
  }

  Future<String> _getOrCreateDeviceId() async {
    final existing =
        await (_database.select(_database.syncStateLocal)
              ..where((tbl) => tbl.key.equals(SyncStateKeys.deviceId)))
            .getSingleOrNull();
    if (existing != null && (existing.value?.isNotEmpty ?? false)) {
      return existing.value!;
    }

    final deviceId = _uuid.v4();
    await _database
        .into(_database.syncStateLocal)
        .insertOnConflictUpdate(
          SyncStateLocalCompanion.insert(
            key: SyncStateKeys.deviceId,
            value: Value(deviceId),
            updatedAt: DateTime.now(),
          ),
        );
    return deviceId;
  }

  Future<void> _recordQueueFailure(SyncQueueLocalData row, String error) async {
    final nextAttemptCount = row.attemptCount + 1;
    final retryDelayMinutes = nextAttemptCount <= 1 ? 1 : nextAttemptCount * 2;
    await (_database.update(
      _database.syncQueueLocal,
    )..where((tbl) => tbl.id.equals(row.id))).write(
      SyncQueueLocalCompanion(
        attemptCount: Value(nextAttemptCount),
        lastError: Value(error),
        nextRetryAt: Value(
          DateTime.now().add(Duration(minutes: retryDelayMinutes)),
        ),
        updatedAt: Value(DateTime.now()),
      ),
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

  Future<void> _markWorkoutSessionSynced(String id) => _markSynced(
    _database.workoutSessionsLocal,
    _database.workoutSessionsLocal.id.equals(id),
    WorkoutSessionsLocalCompanion(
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

  Future<int> _countRows<T extends Table, D>(
    TableInfo<T, D> table,
    Expression<bool> Function(T table) predicate,
  ) async {
    final rows = await (_database.select(table)..where(predicate)).get();
    return rows.length;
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
}
