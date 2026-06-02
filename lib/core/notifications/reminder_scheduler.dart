import '../../features/routines/domain/entities/user_routine.dart';
import '../../features/routines/domain/routine_weekdays.dart';
import 'local_notifications_service.dart';
import 'notifications_repository.dart';

class ReminderScheduler {
  ReminderScheduler(this._notifications, this._repository);

  final LocalNotificationsService _notifications;
  final NotificationsRepository _repository;

  Future<void> syncRoutineReminders(UserRoutine? routine) async {
    final settings = await _repository.getSettings();
    if (!settings.notificationsEnabled || !settings.workoutRemindersEnabled) {
      await _cancelForRoutine(routine);
      return;
    }

    for (final day in routine?.days ?? const <RoutineDayDraft>[]) {
      final notificationId = _repository.workoutReminderNotificationId(day.id);
      if (!day.reminderEnabled ||
          day.reminderHour == null ||
          day.reminderMinute == null) {
        await _notifications.cancel(notificationId);
        continue;
      }

      await _notifications.scheduleWeeklyWorkoutReminder(
        notificationId: notificationId,
        weekdayKey: day.weekdayKey,
        hour: day.reminderHour!,
        minute: day.reminderMinute!,
        title: 'Today: ${day.title}',
        body:
            'Your ${day.weekdayLabel} workout is scheduled for ${_formatTime(day.reminderHour!, day.reminderMinute!)}',
        payload: day.id,
      );
    }
  }

  Future<void> cancelReminderForDay(String routineDayId) async {
    await _notifications.cancel(
      _repository.workoutReminderNotificationId(routineDayId),
    );
  }

  Future<void> syncInboxFromRoutine(UserRoutine? routine) async {
    if (routine == null) {
      return;
    }

    final settings = await _repository.getSettings();
    if (!settings.notificationsEnabled || !settings.workoutRemindersEnabled) {
      return;
    }

    final now = DateTime.now();
    final weekStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));

    for (final day in routine.days) {
      if (!day.reminderEnabled ||
          day.reminderHour == null ||
          day.reminderMinute == null) {
        continue;
      }

      final dayOffset = orderedRoutineWeekdayKeys.indexOf(day.weekdayKey);
      if (dayOffset < 0) {
        continue;
      }

      final occurrence = weekStart
          .add(Duration(days: dayOffset))
          .copyWith(hour: day.reminderHour, minute: day.reminderMinute);
      if (occurrence.isAfter(now)) {
        continue;
      }

      final inboxKey = _repository.reminderInboxKey(day.id, occurrence);
      await _repository.upsertWorkoutReminderInboxItem(
        reminderKey: inboxKey,
        title: 'Today: ${day.title}',
        body:
            'Your ${day.weekdayLabel} workout was scheduled for ${_formatTime(day.reminderHour!, day.reminderMinute!)}',
        createdAt: occurrence,
        payload: {
          'routine_day_id': day.id,
          'weekday_key': day.weekdayKey,
          'workout_title': day.title,
        },
      );
    }
  }

  Future<void> _cancelForRoutine(UserRoutine? routine) async {
    for (final day in routine?.days ?? const <RoutineDayDraft>[]) {
      await cancelReminderForDay(day.id);
    }
  }

  String _formatTime(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }
}
