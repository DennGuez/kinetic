import 'package:async/async.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/local/app_database.dart';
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
    final exerciseId = _uuid.v4();
    final existingCount = await _exerciseCountForDay(dayId);
    final ownerUserId = await _userIdForDay(dayId);

    await _database.transaction(() async {
      await _database
          .into(_database.exercisesLocal)
          .insert(
            ExercisesLocalCompanion.insert(
              id: exerciseId,
              createdBy: Value(ownerUserId),
              name: input.name,
              category: const Value('Custom'),
              description: const Value(null),
              isSystem: const Value(false),
              createdAt: now,
              updatedAt: now,
              syncStatus: const Value(SyncStatuses.pendingCreate),
            ),
          );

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
    final row = await (_database.select(
      _database.routineDayExercisesLocal,
    )..where((tbl) => tbl.id.equals(exerciseRowId))).getSingle();

    await _database.transaction(() async {
      if (row.exerciseId != null) {
        await (_database.update(
          _database.exercisesLocal,
        )..where((tbl) => tbl.id.equals(row.exerciseId!))).write(
          ExercisesLocalCompanion(
            name: Value(input.name),
            updatedAt: Value(now),
            syncStatus: const Value(SyncStatuses.pendingUpdate),
          ),
        );
      }

      await (_database.update(
        _database.routineDayExercisesLocal,
      )..where((tbl) => tbl.id.equals(exerciseRowId))).write(
        RoutineDayExercisesLocalCompanion(
          exerciseName: Value(input.name),
          targetSets: Value(input.sets),
          targetReps: Value(input.reps),
          targetWeightKg: Value(input.weightKg),
          restSeconds: Value(input.restSeconds),
          updatedAt: Value(now),
          syncStatus: const Value(SyncStatuses.pendingUpdate),
        ),
      );
    });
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

  Future<String?> _userIdForDay(String dayId) async {
    final day = await (_database.select(
      _database.routineDaysLocal,
    )..where((tbl) => tbl.id.equals(dayId))).getSingle();
    final routine = await (_database.select(
      _database.routinesLocal,
    )..where((tbl) => tbl.id.equals(day.routineId))).getSingle();
    return routine.userId;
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

      final defaultDays = [
        (
          title: 'Day 1: Push',
          exercises: const [
            RoutineExerciseInput(
              name: 'Barbell Bench Press',
              sets: 4,
              reps: '8-10',
              weightKg: 85,
              restSeconds: 90,
            ),
            RoutineExerciseInput(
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
          exercises: const [
            RoutineExerciseInput(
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
          final exerciseId = _uuid.v4();

          await _database
              .into(_database.exercisesLocal)
              .insert(
                ExercisesLocalCompanion.insert(
                  id: exerciseId,
                  createdBy: Value(userId),
                  name: exercise.name,
                  category: const Value('Custom'),
                  createdAt: now,
                  updatedAt: now,
                  syncStatus: const Value(SyncStatuses.pendingCreate),
                ),
              );

          await _database
              .into(_database.routineDayExercisesLocal)
              .insert(
                RoutineDayExercisesLocalCompanion.insert(
                  id: _uuid.v4(),
                  routineDayId: dayId,
                  exerciseId: Value(exerciseId),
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
}
