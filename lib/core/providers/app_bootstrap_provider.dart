import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';

import '../providers/notifications_provider.dart';
import '../../features/profile/presentation/providers/profile_providers.dart';
import '../../features/workout/presentation/providers/workout_providers.dart';
import '../sync/sync_service.dart';
import 'session_provider.dart';
import 'sync_provider.dart';

final appBootstrapProvider = FutureProvider<void>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return;
  }

  try {
    await ref.read(workoutRepositoryProvider).seedExercisesIfEmpty();
    await ref.watch(profileBootstrapProvider.future);
    unawaited(
      ref.read(syncServiceProvider).syncNow().catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        debugPrint('post-login sync failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }),
    );
    unawaited(
      ref.read(notificationBootstrapProvider.future).catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        debugPrint('notificationBootstrapProvider failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }),
    );
  } catch (error, stackTrace) {
    if (SyncService.isRecoverableSchemaError(error)) {
      debugPrint(
        'appBootstrapProvider: running in local-only mode until the Supabase backup schema is deployed: $error',
      );
      return;
    }

    debugPrint('appBootstrapProvider failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    rethrow;
  }
});
