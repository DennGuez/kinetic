import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../features/routines/presentation/providers/routine_providers.dart';
import '../notifications/local_notifications_service.dart';
import '../notifications/notifications_repository.dart';
import '../notifications/reminder_scheduler.dart';
import 'database_provider.dart';

final localNotificationsServiceProvider = Provider<LocalNotificationsService>((
  ref,
) {
  return LocalNotificationsService();
});

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  final database = ref.watch(appDatabaseProvider);
  return NotificationsRepository(database, const Uuid());
});

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) {
  final notifications = ref.watch(localNotificationsServiceProvider);
  final repository = ref.watch(notificationsRepositoryProvider);
  return ReminderScheduler(notifications, repository);
});

final notificationsInboxProvider = StreamProvider<List<NotificationsInboxItem>>(
  (ref) {
    final repository = ref.watch(notificationsRepositoryProvider);
    return repository.watchInbox();
  },
);

final unreadNotificationsCountProvider = StreamProvider<int>((ref) {
  final repository = ref.watch(notificationsRepositoryProvider);
  return repository.watchUnreadCount();
});

final notificationSettingsProvider = StreamProvider<NotificationSettingsModel>((
  ref,
) {
  final repository = ref.watch(notificationsRepositoryProvider);
  return repository.watchSettings();
});

final notificationBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.read(localNotificationsServiceProvider).initialize();
  await ref.read(notificationsRepositoryProvider).getSettings();
  final routine = await ref.read(activeRoutineProvider.future);
  await ref.read(reminderSchedulerProvider).syncRoutineReminders(routine);
  await ref.read(reminderSchedulerProvider).syncInboxFromRoutine(routine);
});
