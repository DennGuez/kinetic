import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/session_provider.dart';
import '../../data/profile_repository.dart';
import '../../domain/entities/app_profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return ProfileRepository(database);
});

final profileBootstrapProvider = FutureProvider<void>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return;
  }

  final repository = ref.watch(profileRepositoryProvider);
  await repository.ensureProfileForUser(user);
});

final currentProfileProvider = StreamProvider<AppProfile?>((ref) async* {
  ref.watch(profileBootstrapProvider);
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    yield null;
    return;
  }

  final repository = ref.watch(profileRepositoryProvider);
  yield* repository.watchProfile(user.id);
});
