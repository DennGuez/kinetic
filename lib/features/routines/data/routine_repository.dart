import 'dart:convert';

import 'package:async/async.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/local/app_database.dart';
import '../../../core/sync/sync_queue.dart';
import '../domain/entities/user_routine.dart';
import '../domain/routine_weekdays.dart';
import '../../workout/domain/entities/exercise.dart';
import '../../workout/domain/exercise_catalog.dart';

class RoutineRepository {
  RoutineRepository(this._database, this._uuid);

  final AppDatabase _database;
  final Uuid _uuid;

  Stream<UserRoutine?> watchActiveRoutine(String userId) {
    final updates = StreamGroup.merge<void>([
      _database
          .tableUpdates(TableUpdateQuery.onTable(_database.routinesLocal))
          .map((_) {}),
      _database
          .tableUpdates(TableUpdateQuery.onTable(_database.routineDaysLocal))
          .map((_) {}),
      _database
          .tableUpdates(
            TableUpdateQuery.onTable(_database.routineDayExercisesLocal),
          )
          .map((_) {}),
      _database
          .tableUpdates(TableUpdateQuery.onTable(_database.exercisesLocal))
          .map((_) {}),
    ]);

    return (() async* {
      yield await getActiveRoutine(userId);
      yield* updates.asyncMap((_) => getActiveRoutine(userId));
    })();
  }

  Future<UserRoutine?> getActiveRoutine(String userId) async {
    return _getActiveRoutine(userId);
  }

  Future<UserRoutine> getOrCreateActiveRoutine(String userId) async {
    final existing = await _getActiveRoutine(userId);
    if (existing != null) {
      return existing;
    }

    await _seedDefaultRoutine(userId);
    return (await _getActiveRoutine(userId))!;
  }

  Future<List<String>> getAvailableWeekdayKeys(String userId) async {
    final routine = await getOrCreateActiveRoutine(userId);
    final usedKeys = routine.days.map((day) => day.weekdayKey).toSet();
    return orderedRoutineWeekdayKeys
        .where((weekdayKey) => !usedKeys.contains(weekdayKey))
        .toList();
  }

  Future<void> addDay(String userId, String weekdayKey, String title) async {
    final routine = await getOrCreateActiveRoutine(userId);
    final now = DateTime.now();
    final normalizedWeekday = _normalizeWeekdayKey(weekdayKey);
    final availableWeekdays = await getAvailableWeekdayKeys(userId);

    if (!availableWeekdays.contains(normalizedWeekday)) {
      throw StateError('weekdayKey is already in use');
    }

    await _database
        .into(_database.routineDaysLocal)
        .insert(
          RoutineDaysLocalCompanion.insert(
            id: _uuid.v4(),
            routineId: routine.id,
            weekdayKey: Value(normalizedWeekday),
            title: title,
            sequenceOrder: Value(routine.days.length),
            createdAt: now,
            updatedAt: now,
            syncStatus: const Value(SyncStatuses.pendingCreate),
          ),
        );

    await _enqueueRoutineSnapshotUpload();
  }

  Future<void> renameDay(String dayId, String title) async {
    await (_database.update(
      _database.routineDaysLocal,
    )..where((tbl) => tbl.id.equals(dayId))).write(
      RoutineDaysLocalCompanion(
        title: Value(title),
        updatedAt: Value(DateTime.now()),
        syncStatus: const Value(SyncStatuses.pendingUpdate),
      ),
    );

    await _enqueueRoutineSnapshotUpload();
  }

  Future<void> updateDayReminder({
    required String dayId,
    required bool reminderEnabled,
    required int? reminderHour,
    required int? reminderMinute,
  }) async {
    await (_database.update(
      _database.routineDaysLocal,
    )..where((tbl) => tbl.id.equals(dayId))).write(
      RoutineDaysLocalCompanion(
        reminderEnabled: Value(reminderEnabled),
        reminderHour: Value(reminderEnabled ? reminderHour : null),
        reminderMinute: Value(reminderEnabled ? reminderMinute : null),
        updatedAt: Value(DateTime.now()),
        syncStatus: const Value(SyncStatuses.pendingUpdate),
      ),
    );

    await _enqueueRoutineSnapshotUpload();
  }

  Future<void> deleteDay(String dayId) async {
    final now = DateTime.now();
    await (_database.update(
      _database.routineDaysLocal,
    )..where((tbl) => tbl.id.equals(dayId))).write(
      RoutineDaysLocalCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatuses.pendingDelete),
      ),
    );

    await _enqueueRoutineSnapshotUpload();
  }

  Future<void> addExercise(String dayId, RoutineExerciseInput input) async {
    final now = DateTime.now();
    final existingCount = await _exerciseCountForDay(dayId);
    final exerciseId = input.exerciseId;
    if (exerciseId == null || exerciseId.isEmpty) {
      throw ArgumentError('exerciseId is required when adding to a routine');
    }

    await _database
        .into(_database.routineDayExercisesLocal)
        .insert(
          RoutineDayExercisesLocalCompanion.insert(
            id: _uuid.v4(),
            routineDayId: dayId,
            exerciseId: Value(exerciseId),
            exerciseName: input.name,
            targetSets: Value(input.sets),
            targetReps: const Value(''),
            targetWeightKg: Value(input.weightKg),
            restSeconds: Value(input.restSeconds),
            sequenceOrder: Value(existingCount),
            createdAt: now,
            updatedAt: now,
            syncStatus: const Value(SyncStatuses.pendingCreate),
          ),
        );

    await _enqueueRoutineSnapshotUpload();
  }

  Future<void> updateExercise(
    String exerciseRowId,
    RoutineExerciseInput input,
  ) async {
    final now = DateTime.now();
    await (_database.update(
      _database.routineDayExercisesLocal,
    )..where((tbl) => tbl.id.equals(exerciseRowId))).write(
      RoutineDayExercisesLocalCompanion(
        targetSets: Value(input.sets),
        targetReps: const Value(''),
        targetWeightKg: Value(input.weightKg),
        restSeconds: Value(input.restSeconds),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatuses.pendingUpdate),
      ),
    );

    await _enqueueRoutineSnapshotUpload();
  }

  Future<Exercise> createExercise({
    required String userId,
    required String name,
    required String category,
  }) async {
    final normalizedName = name.trim();
    final normalizedCategory = normalizeExerciseCategory(category);
    final now = DateTime.now();

    final existing =
        await (_database.select(_database.exercisesLocal)..where(
              (tbl) =>
                  tbl.deletedAt.isNull() &
                  tbl.category.equals(normalizedCategory) &
                  (tbl.createdBy.isNull() | tbl.createdBy.equals(userId)),
            ))
            .get();

    for (final exercise in existing) {
      if (exercise.name.toLowerCase() == normalizedName.toLowerCase()) {
        return _mapExercise(exercise);
      }
    }

    final exerciseId = _uuid.v4();
    await _database
        .into(_database.exercisesLocal)
        .insert(
          ExercisesLocalCompanion.insert(
            id: exerciseId,
            createdBy: Value(userId),
            name: normalizedName,
            category: Value(normalizedCategory),
            description: const Value(null),
            isSystem: const Value(false),
            createdAt: now,
            updatedAt: now,
            syncStatus: const Value(SyncStatuses.pendingCreate),
          ),
        );

    await _enqueueUniqueSyncOperation(
      operation: SyncOperations.uploadCustomExercise,
      entityId: exerciseId,
    );

    return Exercise(
      id: exerciseId,
      name: normalizedName,
      category: normalizedCategory,
      createdBy: userId,
      createdAt: now,
    );
  }

  Future<void> deleteExercise(String exerciseRowId) async {
    final now = DateTime.now();
    await (_database.update(
      _database.routineDayExercisesLocal,
    )..where((tbl) => tbl.id.equals(exerciseRowId))).write(
      RoutineDayExercisesLocalCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatuses.pendingDelete),
      ),
    );

    await _enqueueRoutineSnapshotUpload();
  }

  Future<UserRoutine?> _getActiveRoutine(String userId) async {
    final routineRow =
        await (_database.select(_database.routinesLocal)..where(
              (tbl) =>
                  tbl.userId.equals(userId) &
                  tbl.isActive.equals(true) &
                  tbl.deletedAt.isNull(),
            ))
            .getSingleOrNull();

    if (routineRow == null) {
      return null;
    }

    final dayRows =
        await (_database.select(_database.routineDaysLocal)
              ..where(
                (tbl) =>
                    tbl.routineId.equals(routineRow.id) &
                    tbl.deletedAt.isNull(),
              )
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
            .get();

    final days = <RoutineDayDraft>[];
    for (final dayRow in dayRows) {
      final exerciseRows =
          await (_database.select(_database.routineDayExercisesLocal)
                ..where(
                  (tbl) =>
                      tbl.routineDayId.equals(dayRow.id) &
                      tbl.deletedAt.isNull(),
                )
                ..orderBy([(tbl) => OrderingTerm.asc(tbl.sequenceOrder)]))
              .get();

      days.add(
        RoutineDayDraft(
          id: dayRow.id,
          weekdayKey: dayRow.weekdayKey,
          weekdayLabel: routineWeekdayLabel(dayRow.weekdayKey),
          title: dayRow.title,
          reminderEnabled: dayRow.reminderEnabled,
          reminderHour: dayRow.reminderHour,
          reminderMinute: dayRow.reminderMinute,
          exercises: exerciseRows
              .map(
                (row) => RoutineExerciseDraft(
                  id: row.id,
                  exerciseId: row.exerciseId ?? '',
                  name: row.exerciseName,
                  sets: row.targetSets,
                  weightKg: row.targetWeightKg ?? 0,
                  restSeconds: row.restSeconds ?? 0,
                ),
              )
              .toList(),
        ),
      );
    }

    return UserRoutine(id: routineRow.id, title: routineRow.title, days: days);
  }

  Future<int> _exerciseCountForDay(String dayId) async {
    final rows =
        await (_database.select(_database.routineDayExercisesLocal)..where(
              (tbl) => tbl.routineDayId.equals(dayId) & tbl.deletedAt.isNull(),
            ))
            .get();
    return rows.length;
  }

  Future<void> _seedDefaultRoutine(String userId) async {
    final routineId = _uuid.v4();
    final now = DateTime.now();

    await _database
        .into(_database.routinesLocal)
        .insert(
          RoutinesLocalCompanion.insert(
            id: routineId,
            userId: userId,
            title: const Value('My Routine'),
            createdAt: now,
            updatedAt: now,
          ),
        );

    await _enqueueRoutineSnapshotUpload();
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

  String _normalizeWeekdayKey(String weekdayKey) {
    final normalized = weekdayKey.trim().toLowerCase();
    if (!orderedRoutineWeekdayKeys.contains(normalized)) {
      throw ArgumentError('Invalid weekday key: $weekdayKey');
    }
    return normalized;
  }

  Future<void> _enqueueRoutineSnapshotUpload() {
    return _enqueueUniqueSyncOperation(
      operation: SyncOperations.uploadRoutineSnapshot,
      entityId: 'routine_snapshot',
    );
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
