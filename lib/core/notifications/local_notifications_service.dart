import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationPermissionStatuses {
  static const unknown = 'unknown';
  static const granted = 'granted';
  static const denied = 'denied';
}

class NotificationChannels {
  static const workoutReminders = 'workout_reminders';
  static const restAlerts = 'rest_alerts';
}

class LocalNotificationsService {
  LocalNotificationsService();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    tz.initializeTimeZones();
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone));
    } catch (_) {
      tz.setLocalLocation(tz.local);
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(android: android, iOS: ios);
    await _plugin.initialize(settings);
    _initialized = true;
  }

  Future<String> requestPermissions() async {
    await initialize();

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final mac = _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();

    final androidGranted = await android?.requestNotificationsPermission();
    final iosGranted = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    final macGranted = await mac?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );

    final granted = androidGranted ?? iosGranted ?? macGranted ?? true;
    return granted
        ? NotificationPermissionStatuses.granted
        : NotificationPermissionStatuses.denied;
  }

  Future<void> scheduleWeeklyWorkoutReminder({
    required int notificationId,
    required String weekdayKey,
    required int hour,
    required int minute,
    required String title,
    required String body,
    required String payload,
  }) async {
    await initialize();
    final schedule = _nextWeeklyInstance(
      weekdayKey: weekdayKey,
      hour: hour,
      minute: minute,
    );

    await _plugin.zonedSchedule(
      notificationId,
      title,
      body,
      schedule,
      NotificationDetails(
        android: AndroidNotificationDetails(
          NotificationChannels.workoutReminders,
          'Workout reminders',
          channelDescription: 'Weekly workout reminder notifications',
          icon: 'ic_notification',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: payload,
    );
  }

  Future<void> cancel(int notificationId) async {
    await initialize();
    await _plugin.cancel(notificationId);
  }

  Future<void> showRestFinishedNotification() async {
    await initialize();
    await _plugin.show(
      900001,
      'Rest finished',
      'Ready for your next set',
      NotificationDetails(
        android: AndroidNotificationDetails(
          NotificationChannels.restAlerts,
          'Rest alerts',
          channelDescription: 'Alerts when your rest timer finishes',
          icon: 'ic_notification',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: 'rest_finished',
    );
  }

  tz.TZDateTime _nextWeeklyInstance({
    required String weekdayKey,
    required int hour,
    required int minute,
  }) {
    final now = tz.TZDateTime.now(tz.local);
    final targetWeekday = switch (weekdayKey) {
      'monday' => DateTime.monday,
      'tuesday' => DateTime.tuesday,
      'wednesday' => DateTime.wednesday,
      'thursday' => DateTime.thursday,
      'friday' => DateTime.friday,
      'saturday' => DateTime.saturday,
      'sunday' => DateTime.sunday,
      _ => DateTime.monday,
    };

    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    while (scheduled.weekday != targetWeekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
      scheduled = tz.TZDateTime(
        tz.local,
        scheduled.year,
        scheduled.month,
        scheduled.day,
        hour,
        minute,
      );
    }

    return scheduled;
  }
}
