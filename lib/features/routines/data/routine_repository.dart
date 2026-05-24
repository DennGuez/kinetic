import 'package:async/async.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/local/app_database.dart';
import '../../workout/domain/entities/exercise.dart';
import '../../workout/domain/exercise_catalog.dart';
import '../domain/entities/user_routine.dart';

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
      yield await getOrCreateActiveRoutine(userId);
      yield* updates.asyncMap((_) => getOrCreateActiveRoutine(userId));
    })();
  }

  Future<UserRoutine> getOrCreateActiveRoutine(String userId) async {
    final existing = await _getActiveRoutine(userId);
    if (existing != null) {
      return existing;
    }

    await _seedDefaultRoutine(userId);
    return (await _getActiveRoutine(userId))!;
  }

  Future<void> addDay(String userId, String title) async {
    final routine = await getOrCreateActiveRoutine(userId);
    final now = DateTime.now();

    await _database
        .into(_database.routineDaysLocal)
        .insert(
          RoutineDaysLocalCompanion.insert(
            id: _uuid.v4(),
            routineId: routine.id,
            title: title,
            sequenceOrder: Value(routine.days.length),
            createdAt: now,
            updatedAt: now,
            syncStatus: const Value(SyncStatuses.pendingCreate),
          ),
        );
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
  }

  Future<void> addExercise(String dayId, RoutineExerciseInput input) async {
    final now = DateTime.now();
    final existingCount = await _exerciseCountForDay(dayId);
    final exerciseId = input.exerciseId;
    if (exerciseId == null || exerciseId.isEmpty) {
      throw ArgumentError('exerciseId is required when adding to a routine');
    }

    await _database.transaction(() async {
      await _database
          .into(_database.routineDayExercisesLocal)
          .insert(
            RoutineDayExercisesLocalCompanion.insert(
              id: _uuid.v4(),
              routineDayId: dayId,
              exerciseId: Value(exerciseId),
              exerciseName: input.name,
              targetSets: Value(input.sets),
              targetReps: Value(input.reps),
              targetWeightKg: Value(input.weightKg),
              restSeconds: Value(input.restSeconds),
              sequenceOrder: Value(existingCount),
              createdAt: now,
              updatedAt: now,
              syncStatus: const Value(SyncStatuses.pendingCreate),
            ),
          );
    });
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
        targetReps: Value(input.reps),
        targetWeightKg: Value(input.weightKg),
        restSeconds: Value(input.restSeconds),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatuses.pendingUpdate),
      ),
    );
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
          title: dayRow.title,
          exercises: exerciseRows
              .map(
                (row) => RoutineExerciseDraft(
                  id: row.id,
                  exerciseId: row.exerciseId ?? '',
                  name: row.exerciseName,
                  sets: row.targetSets,
                  reps: row.targetReps,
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

    await _database.transaction(() async {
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

      final benchPressId = await _ensureExerciseReference(
        userId,
        name: 'Barbell Bench Press',
        category: 'Chest',
      );
      final inclinePressId = await _ensureExerciseReference(
        userId,
        name: 'Incline Dumbbell Press',
        category: 'Chest',
      );
      final deadliftId = await _ensureExerciseReference(
        userId,
        name: 'Deadlift',
        category: 'Back',
      );

      final defaultDays = [
        (
          title: 'Day 1: Push',
          exercises: [
            RoutineExerciseInput(
              exerciseId: benchPressId,
              name: 'Barbell Bench Press',
              sets: 4,
              reps: '8-10',
              weightKg: 85,
              restSeconds: 90,
            ),
            RoutineExerciseInput(
              exerciseId: inclinePressId,
              name: 'Incline Dumbbell Press',
              sets: 3,
              reps: '10-12',
              weightKg: 30,
              restSeconds: 75,
            ),
          ],
        ),
        (
          title: 'Day 2: Pull',
          exercises: [
            RoutineExerciseInput(
              exerciseId: deadliftId,
              name: 'Deadlift',
              sets: 3,
              reps: '5',
              weightKg: 140,
              restSeconds: 120,
            ),
          ],
        ),
      ];

      for (var dayIndex = 0; dayIndex < defaultDays.length; dayIndex += 1) {
        final dayId = _uuid.v4();
        final day = defaultDays[dayIndex];

        await _database
            .into(_database.routineDaysLocal)
            .insert(
              RoutineDaysLocalCompanion.insert(
                id: dayId,
                routineId: routineId,
                title: day.title,
                sequenceOrder: Value(dayIndex),
                createdAt: now,
                updatedAt: now,
              ),
            );

        for (
          var exerciseIndex = 0;
          exerciseIndex < day.exercises.length;
          exerciseIndex += 1
        ) {
          final exercise = day.exercises[exerciseIndex];

          await _database
              .into(_database.routineDayExercisesLocal)
              .insert(
                RoutineDayExercisesLocalCompanion.insert(
                  id: _uuid.v4(),
                  routineDayId: dayId,
                  exerciseId: Value(exercise.exerciseId),
                  exerciseName: exercise.name,
                  targetSets: Value(exercise.sets),
                  targetReps: Value(exercise.reps),
                  targetWeightKg: Value(exercise.weightKg),
                  restSeconds: Value(exercise.restSeconds),
                  sequenceOrder: Value(exerciseIndex),
                  createdAt: now,
                  updatedAt: now,
                ),
              );
        }
      }
    });
  }

  Future<String> _ensureExerciseReference(
    String userId, {
    required String name,
    required String category,
  }) async {
    final normalizedCategory = normalizeExerciseCategory(category);
    final matches =
        await (_database.select(_database.exercisesLocal)..where(
              (tbl) =>
                  tbl.deletedAt.isNull() &
                  tbl.category.equals(normalizedCategory) &
                  (tbl.createdBy.isNull() | tbl.createdBy.equals(userId)),
            ))
            .get();

    for (final exercise in matches) {
      if (exercise.name.toLowerCase() == name.toLowerCase()) {
        return exercise.id;
      }
    }

    return (await createExercise(
      userId: userId,
      name: name,
      category: normalizedCategory,
    )).id;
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
}
