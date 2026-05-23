import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/providers/session_provider.dart';
import '../../data/routine_repository.dart';
import '../../domain/entities/user_routine.dart';
import '../../../../core/providers/database_provider.dart';

final routineRepositoryProvider = Provider<RoutineRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return RoutineRepository(database, const Uuid());
});

final activeRoutineProvider = StreamProvider<UserRoutine?>((ref) async* {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    yield null;
    return;
  }

  final repository = ref.watch(routineRepositoryProvider);
  yield* repository.watchActiveRoutine(user.id);
});
