import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/supabase_provider.dart';
import '../../../../core/providers/sync_provider.dart';
import '../../data/repositories/offline_first_workout_repository.dart';
import '../../domain/entities/active_workout_snapshot.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/session_exercise.dart';
import '../../domain/entities/workout_session.dart';
import '../../domain/entities/workout_set.dart';
import '../../domain/value_objects/workout_stats.dart';
import 'package:uuid/uuid.dart';

final workoutRepositoryProvider = Provider<OfflineFirstWorkoutRepository>((
  ref,
) {
  final database = ref.watch(appDatabaseProvider);
  final supabase = ref.watch(supabaseProvider);
  return OfflineFirstWorkoutRepository(database, supabase, const Uuid());
});

final exercisesProvider = StreamProvider<List<Exercise>>((ref) {
  final repository = ref.watch(workoutRepositoryProvider);
  return repository.watchExercises();
});

final workoutSessionsProvider = StreamProvider<List<WorkoutSession>>((ref) {
  final repository = ref.watch(workoutRepositoryProvider);
  return repository.watchWorkoutSessions();
});

final workoutStatsProvider = Provider<AsyncValue<WorkoutStats>>((ref) {
  final sessions = ref.watch(workoutSessionsProvider);
  return sessions.whenData(WorkoutStats.fromSessions);
});

final weeklyWorkoutCardsProvider =
    Provider<AsyncValue<List<WeeklyWorkoutCardViewModel>>>((ref) {
      final sessions = ref.watch(workoutSessionsProvider);
      return sessions.whenData(_buildWeeklyWorkoutCards);
    });

List<WeeklyWorkoutCardViewModel> _buildWeeklyWorkoutCards(
  List<WorkoutSession> sessions,
) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final monday = today.subtract(Duration(days: now.weekday - 1));
  const daysOfWeek = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  return List.generate(7, (index) {
    final dayDate = monday.add(Duration(days: index));
    final sessionForDay = sessions.cast<WorkoutSession?>().firstWhere((
      session,
    ) {
      if (session?.completedAt == null) {
        return false;
      }

      final completedAt = session!.completedAt!;
      final completedDate = DateTime(
        completedAt.year,
        completedAt.month,
        completedAt.day,
      );

      return completedDate.isAtSameMomentAs(dayDate);
    }, orElse: () => null);

    if (sessionForDay != null) {
      return WeeklyWorkoutCardViewModel(
        dayName: daysOfWeek[index],
        workoutName: sessionForDay.name,
        state: WeeklyWorkoutCardState.completed,
      );
    }

    if (dayDate.isAtSameMomentAs(today)) {
      return WeeklyWorkoutCardViewModel(
        dayName: daysOfWeek[index],
        workoutName: 'Log your workout',
        state: WeeklyWorkoutCardState.current,
      );
    }

    return WeeklyWorkoutCardViewModel(
      dayName: daysOfWeek[index],
      workoutName: dayDate.isBefore(today) ? 'Rest Day' : 'Rest',
      state: WeeklyWorkoutCardState.pending,
    );
  });
}

class ActiveWorkoutState {
  final WorkoutSession session;
  final List<SessionExercise> exercises;
  final Map<String, List<WorkoutSet>> sets;

  const ActiveWorkoutState({
    required this.session,
    required this.exercises,
    required this.sets,
  });

  ActiveWorkoutState copyWith({
    WorkoutSession? session,
    List<SessionExercise>? exercises,
    Map<String, List<WorkoutSet>>? sets,
  }) {
    return ActiveWorkoutState(
      session: session ?? this.session,
      exercises: exercises ?? this.exercises,
      sets: sets ?? this.sets,
    );
  }
}

final activeWorkoutProvider =
    NotifierProvider<ActiveWorkoutNotifier, ActiveWorkoutState?>(
      ActiveWorkoutNotifier.new,
    );

class ActiveWorkoutNotifier extends Notifier<ActiveWorkoutState?> {
  OfflineFirstWorkoutRepository get _repository =>
      ref.read(workoutRepositoryProvider);
  Future<void> _sync() => ref.read(syncServiceProvider).syncNow();

  @override
  ActiveWorkoutState? build() {
    ref.listen<AsyncValue<ActiveWorkoutSnapshot?>>(
      activeWorkoutSnapshotProvider,
      (_, next) {
        next.whenData((snapshot) {
          if (snapshot == null) {
            state = null;
            return;
          }

          state = ActiveWorkoutState(
            session: snapshot.session,
            exercises: snapshot.exercises,
            sets: snapshot.sets,
          );
        });
      },
    );

    final snapshot = ref.read(activeWorkoutSnapshotProvider).asData?.value;
    if (snapshot == null) {
      return null;
    }

    return ActiveWorkoutState(
      session: snapshot.session,
      exercises: snapshot.exercises,
      sets: snapshot.sets,
    );
  }

  Future<void> startWorkout({String name = 'Entrenamiento'}) async {
    final session = await _repository.startSession(name: name);
    state = ActiveWorkoutState(
      session: session,
      exercises: const [],
      sets: const {},
    );
    await _sync();
  }

  Future<void> startWorkoutFromRoutineDay(String routineDayId) async {
    final snapshot = await _repository.startSessionFromRoutineDay(
      routineDayId: routineDayId,
    );
    state = ActiveWorkoutState(
      session: snapshot.session,
      exercises: snapshot.exercises,
      sets: snapshot.sets,
    );
    await _sync();
  }

  Future<void> cancelWorkout() async {
    final current = state;
    if (current == null) {
      return;
    }

    await _repository.deleteSession(current.session.id);
    state = null;
    await _sync();
  }

  Future<void> completeWorkout({String? notes}) async {
    final current = state;
    if (current == null) {
      return;
    }

    await _repository.completeSession(current.session.id, notes: notes);
    state = null;
    await _sync();
  }

  Future<void> addExercise(String exerciseId) async {
    final current = state;
    if (current == null) {
      return;
    }

    final sessionExercise = await _repository.addExerciseToSession(
      sessionId: current.session.id,
      exerciseId: exerciseId,
      sequenceOrder: current.exercises.length,
    );

    final updatedExercises = List<SessionExercise>.from(current.exercises)
      ..add(sessionExercise);
    final updatedSets = Map<String, List<WorkoutSet>>.from(current.sets)
      ..[sessionExercise.id] = [];

    state = current.copyWith(exercises: updatedExercises, sets: updatedSets);
    await _sync();
  }

  Future<void> addSet(String sessionExerciseId, double weight, int reps) async {
    final current = state;
    if (current == null) {
      return;
    }

    final currentSets = current.sets[sessionExerciseId] ?? const [];
    final newSet = await _repository.addSet(
      sessionExerciseId: sessionExerciseId,
      weight: weight,
      reps: reps,
      sequenceOrder: currentSets.length,
    );

    final updatedSets = Map<String, List<WorkoutSet>>.from(current.sets)
      ..[sessionExerciseId] = (List<WorkoutSet>.from(currentSets)..add(newSet));

    state = current.copyWith(sets: updatedSets);
    await _sync();
  }

  Future<void> toggleSetCompleted(
    String setId,
    String sessionExerciseId,
  ) async {
    final current = state;
    if (current == null) {
      return;
    }

    final currentSets = current.sets[sessionExerciseId] ?? const [];
    final setIndex = currentSets.indexWhere((set) => set.id == setId);
    if (setIndex < 0) {
      return;
    }

    final updatedSet = currentSets[setIndex].copyWith(
      isCompleted: !currentSets[setIndex].isCompleted,
    );
    final savedSet = await _repository.updateSet(updatedSet);
    final nextSets = List<WorkoutSet>.from(currentSets)..[setIndex] = savedSet;

    state = current.copyWith(
      sets: Map<String, List<WorkoutSet>>.from(current.sets)
        ..[sessionExerciseId] = nextSets,
    );
    await _sync();
  }

  Future<void> updateSetValues(
    String setId,
    String sessionExerciseId,
    double weight,
    int reps,
  ) async {
    final current = state;
    if (current == null) {
      return;
    }

    final currentSets = current.sets[sessionExerciseId] ?? const [];
    final setIndex = currentSets.indexWhere((set) => set.id == setId);
    if (setIndex < 0) {
      return;
    }

    final updatedSet = currentSets[setIndex].copyWith(
      weight: weight,
      reps: reps,
    );
    final savedSet = await _repository.updateSet(updatedSet);
    final nextSets = List<WorkoutSet>.from(currentSets)..[setIndex] = savedSet;

    state = current.copyWith(
      sets: Map<String, List<WorkoutSet>>.from(current.sets)
        ..[sessionExerciseId] = nextSets,
    );
    await _sync();
  }

  Future<void> deleteSet(String setId, String sessionExerciseId) async {
    final current = state;
    if (current == null) {
      return;
    }

    await _repository.deleteSet(setId);
    final currentSets = current.sets[sessionExerciseId] ?? const [];
    final nextSets = List<WorkoutSet>.from(currentSets)
      ..removeWhere((set) => set.id == setId);

    state = current.copyWith(
      sets: Map<String, List<WorkoutSet>>.from(current.sets)
        ..[sessionExerciseId] = nextSets,
    );
    await _sync();
  }
}

final activeWorkoutSnapshotProvider = StreamProvider<ActiveWorkoutSnapshot?>((
  ref,
) {
  final repository = ref.watch(workoutRepositoryProvider);
  return repository.watchActiveWorkout();
});

enum WeeklyWorkoutCardState { completed, current, pending }

class WeeklyWorkoutCardViewModel {
  final String dayName;
  final String workoutName;
  final WeeklyWorkoutCardState state;

  const WeeklyWorkoutCardViewModel({
    required this.dayName,
    required this.workoutName,
    required this.state,
  });
}
