import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class SyncStatuses {
  static const synced = 'synced';
  static const pendingCreate = 'pending_create';
  static const pendingUpdate = 'pending_update';
  static const pendingDelete = 'pending_delete';
  static const conflict = 'conflict';
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final file = File(p.join(documentsDirectory.path, 'kinetic.sqlite'));
    return NativeDatabase(file);
  });
}

class ProfilesLocal extends Table {
  TextColumn get id => text()();
  TextColumn get displayName => text().nullable()();
  TextColumn get avatarUrl => text().nullable()();
  TextColumn get weightUnit => text().withDefault(const Constant('kg'))();
  TextColumn get membershipLabel =>
      text().withDefault(const Constant('Pro Member'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(const Constant(SyncStatuses.synced))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class ExercisesLocal extends Table {
  TextColumn get id => text()();
  TextColumn get createdBy => text().nullable()();
  TextColumn get name => text()();
  TextColumn get category => text().withDefault(const Constant('General'))();
  TextColumn get description => text().nullable()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(const Constant(SyncStatuses.synced))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class RoutinesLocal extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get title => text().withDefault(const Constant('My Routine'))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(const Constant(SyncStatuses.pendingCreate))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class RoutineDaysLocal extends Table {
  TextColumn get id => text()();
  TextColumn get routineId => text().references(RoutinesLocal, #id)();
  TextColumn get weekdayKey => text().withDefault(const Constant('monday'))();
  TextColumn get title => text()();
  BoolColumn get reminderEnabled =>
      boolean().withDefault(const Constant(false))();
  IntColumn get reminderHour => integer().nullable()();
  IntColumn get reminderMinute => integer().nullable()();
  IntColumn get sequenceOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(const Constant(SyncStatuses.pendingCreate))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class RoutineDayExercisesLocal extends Table {
  TextColumn get id => text()();
  TextColumn get routineDayId => text().references(RoutineDaysLocal, #id)();
  TextColumn get exerciseId =>
      text().nullable().references(ExercisesLocal, #id)();
  TextColumn get exerciseName => text()();
  IntColumn get targetSets => integer().withDefault(const Constant(0))();
  TextColumn get targetReps => text().withDefault(const Constant(''))();
  RealColumn get targetWeightKg => real().nullable()();
  IntColumn get restSeconds => integer().nullable()();
  IntColumn get sequenceOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(const Constant(SyncStatuses.pendingCreate))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class WorkoutSessionsLocal extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get name => text()();
  TextColumn get routineDayId => text().nullable()();
  DateTimeColumn get startedAt => dateTime()();
  IntColumn get activeDurationSeconds =>
      integer().withDefault(const Constant(0))();
  DateTimeColumn get timerStartedAt => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(const Constant(SyncStatuses.pendingCreate))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class WorkoutSessionExercisesLocal extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().references(WorkoutSessionsLocal, #id)();
  TextColumn get exerciseId =>
      text().nullable().references(ExercisesLocal, #id)();
  TextColumn get sourceRoutineDayExerciseId => text().nullable()();
  TextColumn get exerciseName => text()();
  IntColumn get targetSets => integer().withDefault(const Constant(0))();
  TextColumn get targetReps => text().withDefault(const Constant(''))();
  RealColumn get targetWeightKg => real().nullable()();
  IntColumn get restSeconds => integer().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get sequenceOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(const Constant(SyncStatuses.pendingCreate))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class WorkoutSetsLocal extends Table {
  TextColumn get id => text()();
  TextColumn get sessionExerciseId =>
      text().references(WorkoutSessionExercisesLocal, #id)();
  RealColumn get weight => real().withDefault(const Constant(0))();
  IntColumn get reps => integer().withDefault(const Constant(0))();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  IntColumn get sequenceOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(const Constant(SyncStatuses.pendingCreate))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class SyncQueueLocal extends Table {
  TextColumn get id => text()();
  TextColumn get operation => text()();
  TextColumn get entityId => text()();
  TextColumn get payload => text().nullable()();
  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get nextRetryAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class SyncStateLocal extends Table {
  TextColumn get key => text()();
  TextColumn get value => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

class NotificationsInboxLocal extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  TextColumn get payloadJson => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get readAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class NotificationSettingsLocal extends Table {
  TextColumn get id => text()();
  BoolColumn get notificationsEnabled =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get restAlertsEnabled =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get workoutRemindersEnabled =>
      boolean().withDefault(const Constant(true))();
  TextColumn get permissionStatus =>
      text().withDefault(const Constant('unknown'))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    ProfilesLocal,
    ExercisesLocal,
    RoutinesLocal,
    RoutineDaysLocal,
    RoutineDayExercisesLocal,
    WorkoutSessionsLocal,
    WorkoutSessionExercisesLocal,
    WorkoutSetsLocal,
    SyncQueueLocal,
    SyncStateLocal,
    NotificationsInboxLocal,
    NotificationSettingsLocal,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 3) {
        await customStatement('PRAGMA foreign_keys = OFF');
        await customStatement('DROP TABLE IF EXISTS workout_sets_local');
        await customStatement(
          'DROP TABLE IF EXISTS workout_session_exercises_local',
        );
        await customStatement('DROP TABLE IF EXISTS workout_sessions_local');
        await customStatement(
          'DROP TABLE IF EXISTS routine_day_exercises_local',
        );
        await customStatement('DROP TABLE IF EXISTS routine_days_local');
        await customStatement('DROP TABLE IF EXISTS routines_local');
        await customStatement('DROP TABLE IF EXISTS exercises_local');
        await customStatement('DROP TABLE IF EXISTS profiles_local');
        await customStatement('DROP TABLE IF EXISTS sync_queue_local');
        await customStatement('DROP TABLE IF EXISTS sync_state_local');
        await customStatement('DROP TABLE IF EXISTS notifications_inbox_local');
        await customStatement(
          'DROP TABLE IF EXISTS notification_settings_local',
        );
        await customStatement('PRAGMA foreign_keys = ON');
        await migrator.createAll();
      } else if (from < 4) {
        await migrator.addColumn(
          routineDaysLocal,
          routineDaysLocal.reminderEnabled,
        );
        await migrator.addColumn(
          routineDaysLocal,
          routineDaysLocal.reminderHour,
        );
        await migrator.addColumn(
          routineDaysLocal,
          routineDaysLocal.reminderMinute,
        );
        await migrator.createTable(notificationsInboxLocal);
        await migrator.createTable(notificationSettingsLocal);
      }

      if (from < 5) {
        await migrator.addColumn(
          workoutSessionsLocal,
          workoutSessionsLocal.activeDurationSeconds as GeneratedColumn<Object>,
        );
        await migrator.addColumn(
          workoutSessionsLocal,
          workoutSessionsLocal.timerStartedAt as GeneratedColumn<Object>,
        );
      }
    },
  );

  Future<void> clearUserData() async {
    await transaction(() async {
      await delete(syncQueueLocal).go();
      await delete(syncStateLocal).go();
      await delete(notificationsInboxLocal).go();
      await delete(notificationSettingsLocal).go();
      await delete(workoutSetsLocal).go();
      await delete(workoutSessionExercisesLocal).go();
      await delete(workoutSessionsLocal).go();
      await delete(routineDayExercisesLocal).go();
      await delete(routineDaysLocal).go();
      await delete(routinesLocal).go();
      await (delete(
        exercisesLocal,
      )..where((tbl) => tbl.createdBy.isNotNull())).go();
      await delete(profilesLocal).go();
    });
  }
}
