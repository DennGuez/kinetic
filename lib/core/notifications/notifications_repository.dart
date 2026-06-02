import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../local/app_database.dart';

class InboxItemType {
  static const workoutReminder = 'workout_reminder';
  static const restFinished = 'rest_finished';
  static const system = 'system';
}

class NotificationSettingsModel {
  const NotificationSettingsModel({
    required this.notificationsEnabled,
    required this.restAlertsEnabled,
    required this.workoutRemindersEnabled,
    required this.permissionStatus,
  });

  final bool notificationsEnabled;
  final bool restAlertsEnabled;
  final bool workoutRemindersEnabled;
  final String permissionStatus;
}

class NotificationsInboxItem {
  const NotificationsInboxItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.readAt,
    required this.payloadJson,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;
  final String? payloadJson;

  bool get isUnread => readAt == null;
}

class NotificationsRepository {
  NotificationsRepository(this._database, this._uuid);

  final AppDatabase _database;
  final Uuid _uuid;

  static const settingsRowId = 'global';

  Stream<List<NotificationsInboxItem>> watchInbox() {
    final query = _database.select(_database.notificationsInboxLocal)
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) => NotificationsInboxItem(
              id: row.id,
              type: row.type,
              title: row.title,
              body: row.body,
              createdAt: row.createdAt,
              readAt: row.readAt,
              payloadJson: row.payloadJson,
            ),
          )
          .toList(),
    );
  }

  Stream<int> watchUnreadCount() {
    final query = _database.select(_database.notificationsInboxLocal)
      ..where((tbl) => tbl.readAt.isNull());
    return query.watch().map((rows) => rows.length);
  }

  Stream<NotificationSettingsModel> watchSettings() {
    final query = _database.select(_database.notificationSettingsLocal)
      ..where((tbl) => tbl.id.equals(settingsRowId));
    return query.watchSingleOrNull().map((row) {
      if (row == null) {
        return const NotificationSettingsModel(
          notificationsEnabled: true,
          restAlertsEnabled: true,
          workoutRemindersEnabled: true,
          permissionStatus: 'unknown',
        );
      }
      return NotificationSettingsModel(
        notificationsEnabled: row.notificationsEnabled,
        restAlertsEnabled: row.restAlertsEnabled,
        workoutRemindersEnabled: row.workoutRemindersEnabled,
        permissionStatus: row.permissionStatus,
      );
    });
  }

  Future<NotificationSettingsModel> getSettings() async {
    final row = await (_database.select(
      _database.notificationSettingsLocal,
    )..where((tbl) => tbl.id.equals(settingsRowId))).getSingleOrNull();
    if (row == null) {
      final settings = const NotificationSettingsModel(
        notificationsEnabled: true,
        restAlertsEnabled: true,
        workoutRemindersEnabled: true,
        permissionStatus: 'unknown',
      );
      await _database
          .into(_database.notificationSettingsLocal)
          .insert(
            NotificationSettingsLocalCompanion.insert(
              id: settingsRowId,
              notificationsEnabled: Value(settings.notificationsEnabled),
              restAlertsEnabled: Value(settings.restAlertsEnabled),
              workoutRemindersEnabled: Value(settings.workoutRemindersEnabled),
              permissionStatus: Value(settings.permissionStatus),
              updatedAt: DateTime.now(),
            ),
          );
      return settings;
    }
    return NotificationSettingsModel(
      notificationsEnabled: row.notificationsEnabled,
      restAlertsEnabled: row.restAlertsEnabled,
      workoutRemindersEnabled: row.workoutRemindersEnabled,
      permissionStatus: row.permissionStatus,
    );
  }

  Future<void> updateSettings({
    bool? notificationsEnabled,
    bool? restAlertsEnabled,
    bool? workoutRemindersEnabled,
    String? permissionStatus,
  }) async {
    final current = await getSettings();
    await _database
        .into(_database.notificationSettingsLocal)
        .insertOnConflictUpdate(
          NotificationSettingsLocalCompanion.insert(
            id: settingsRowId,
            notificationsEnabled: Value(
              notificationsEnabled ?? current.notificationsEnabled,
            ),
            restAlertsEnabled: Value(
              restAlertsEnabled ?? current.restAlertsEnabled,
            ),
            workoutRemindersEnabled: Value(
              workoutRemindersEnabled ?? current.workoutRemindersEnabled,
            ),
            permissionStatus: Value(
              permissionStatus ?? current.permissionStatus,
            ),
            updatedAt: DateTime.now(),
          ),
        );
  }

  Future<void> markRead(String itemId) async {
    await (_database.update(_database.notificationsInboxLocal)
          ..where((tbl) => tbl.id.equals(itemId)))
        .write(NotificationsInboxLocalCompanion(readAt: Value(DateTime.now())));
  }

  Future<void> clearAll() async {
    await _database.delete(_database.notificationsInboxLocal).go();
  }

  Future<void> upsertWorkoutReminderInboxItem({
    required String reminderKey,
    required String title,
    required String body,
    required DateTime createdAt,
    required Map<String, dynamic> payload,
  }) async {
    final existing = await (_database.select(
      _database.notificationsInboxLocal,
    )..where((tbl) => tbl.id.equals(reminderKey))).getSingleOrNull();
    if (existing != null) {
      return;
    }

    await _database
        .into(_database.notificationsInboxLocal)
        .insert(
          NotificationsInboxLocalCompanion.insert(
            id: reminderKey.isEmpty ? _uuid.v4() : reminderKey,
            type: InboxItemType.workoutReminder,
            title: title,
            body: body,
            payloadJson: Value(jsonEncode(payload)),
            createdAt: createdAt,
          ),
        );
  }

  int workoutReminderNotificationId(String routineDayId) {
    return routineDayId.hashCode & 0x7fffffff;
  }

  String reminderInboxKey(String routineDayId, DateTime occurrence) {
    final stamp = occurrence.toIso8601String().split('T').first;
    return 'workout-reminder-$routineDayId-$stamp';
  }
}
