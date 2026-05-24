import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';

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
    await ref.read(syncServiceProvider).pullRemoteToLocal(user.id);
    await ref.watch(profileBootstrapProvider.future);
    await ref.read(workoutRepositoryProvider).seedExercisesIfEmpty();
    await ref.read(syncServiceProvider).syncNow();
  } catch (error, stackTrace) {
    if (SyncService.isRecoverableSchemaError(error)) {
      debugPrint(
        'appBootstrapProvider: running in local-only mode until the Supabase schema is deployed: $error',
      );
      return;
    }

    debugPrint('appBootstrapProvider failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    rethrow;
  }
});
