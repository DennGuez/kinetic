import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/profile/presentation/providers/profile_providers.dart';
import '../../features/workout/presentation/providers/workout_providers.dart';

final appBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(profileBootstrapProvider.future);
  await ref.read(workoutRepositoryProvider).seedExercisesIfEmpty();
});
