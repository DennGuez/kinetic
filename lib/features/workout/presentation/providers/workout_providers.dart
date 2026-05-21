import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../data/datasources/workout_remote_data_source.dart';
import '../../data/repositories/supabase_workout_repository.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/session_exercise.dart';
import '../../domain/entities/workout_session.dart';
import '../../domain/entities/workout_set.dart';
import '../../domain/repositories/workout_repository.dart';
import '../../domain/value_objects/workout_stats.dart';

final workoutRemoteDataSourceProvider = Provider<WorkoutRemoteDataSource>((ref) {
  final supabase = ref.watch(supabaseProvider);
  return WorkoutRemoteDataSource(supabase);
});

final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  final remoteDataSource = ref.watch(workoutRemoteDataSourceProvider);
  return SupabaseWorkoutRepository(remoteDataSource);
});

final exercisesProvider =
    AsyncNotifierProvider<ExercisesNotifier, List<Exercise>>(
      ExercisesNotifier.new,
    );

class ExercisesNotifier extends AsyncNotifier<List<Exercise>> {
  @override
  Future<List<Exercise>> build() async {
    final repository = ref.watch(workoutRepositoryProvider);
    return repository.getExercises();
  }
}

final workoutSessionsProvider =
    AsyncNotifierProvider<WorkoutSessionsNotifier, List<WorkoutSession>>(
      WorkoutSessionsNotifier.new,
    );

class WorkoutSessionsNotifier extends AsyncNotifier<List<WorkoutSession>> {
  @override
  Future<List<WorkoutSession>> build() async {
    final repository = ref.watch(workoutRepositoryProvider);
    return repository.getWorkoutSessions();
  }
}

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
    final sessionForDay = sessions.cast<WorkoutSession?>().firstWhere(
      (session) {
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
      },
      orElse: () => null,
    );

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
  WorkoutRepository get _repository => ref.read(workoutRepositoryProvider);

  @override
  ActiveWorkoutState? build() {
    return null;
  }

  Future<void> startWorkout({String name = 'Entrenamiento'}) async {
    final session = await _repository.startSession(name: name);
    state = ActiveWorkoutState(session: session, exercises: const [], sets: const {});
    ref.invalidate(workoutSessionsProvider);
  }

  Future<void> cancelWorkout() async {
    final current = state;
    if (current == null) {
      return;
    }

    await _repository.deleteSession(current.session.id);
    state = null;
    ref.invalidate(workoutSessionsProvider);
  }

  Future<void> completeWorkout({String? notes}) async {
    final current = state;
    if (current == null) {
      return;
    }

    await _repository.completeSession(current.session.id, notes: notes);
    state = null;
    ref.invalidate(workoutSessionsProvider);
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
      ..[sessionExerciseId] =
          (List<WorkoutSet>.from(currentSets)..add(newSet));

    state = current.copyWith(sets: updatedSets);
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
  }
}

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
