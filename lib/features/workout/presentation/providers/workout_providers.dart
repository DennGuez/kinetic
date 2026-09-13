import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/app_lifecycle_provider.dart';
import '../../../../core/providers/notifications_provider.dart';
import '../../../../core/providers/supabase_provider.dart';
import '../../../../core/providers/sync_provider.dart';
import '../../../routines/domain/entities/user_routine.dart';
import '../../../routines/domain/routine_weekdays.dart';
import '../../../routines/presentation/providers/routine_providers.dart';
import '../../data/repositories/offline_first_workout_repository.dart';
import '../../domain/entities/active_workout_snapshot.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/exercise_history_entry.dart';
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
  final routine = ref.watch(activeRoutineProvider);
  return switch ((sessions, routine)) {
    (
      AsyncData(value: final sessionsValue),
      AsyncData(value: final routineValue),
    ) =>
      AsyncValue.data(_buildWorkoutStats(sessionsValue, routineValue)),
    (AsyncError(:final error, :final stackTrace), _) => AsyncValue.error(
      error,
      stackTrace,
    ),
    (_, AsyncError(:final error, :final stackTrace)) => AsyncValue.error(
      error,
      stackTrace,
    ),
    _ => const AsyncValue.loading(),
  };
});

final weeklyWorkoutCardsProvider =
    Provider<AsyncValue<List<WeeklyWorkoutCardViewModel>>>((ref) {
      final sessions = ref.watch(workoutSessionsProvider);
      final routine = ref.watch(activeRoutineProvider);
      return switch ((sessions, routine)) {
        (
          AsyncData(value: final sessionsValue),
          AsyncData(value: final routineValue),
        ) =>
          AsyncValue.data(
            _buildWeeklyWorkoutCards(sessionsValue, routineValue),
          ),
        (AsyncError(:final error, :final stackTrace), _) => AsyncValue.error(
          error,
          stackTrace,
        ),
        (_, AsyncError(:final error, :final stackTrace)) => AsyncValue.error(
          error,
          stackTrace,
        ),
        _ => const AsyncValue.loading(),
      };
    });

WorkoutStats _buildWorkoutStats(
  List<WorkoutSession> sessions,
  UserRoutine? routine,
) {
  final activeRoutineDayIds = {
    for (final day in routine?.days ?? const <RoutineDayDraft>[]) day.id,
  };
  final completedRoutineDayIds = _completedRoutineDayIdsThisWeek(
    sessions,
    allowedRoutineDayIds: activeRoutineDayIds,
  );
  return WorkoutStats.fromSessions(
    sessions,
    weeklyTarget: routine?.days.length ?? 0,
  ).copyWith(
    completedThisWeek: completedRoutineDayIds.length,
    weeklyProgress: (routine == null || routine.days.isEmpty)
        ? 0
        : (completedRoutineDayIds.length / routine.days.length).clamp(0.0, 1.0),
  );
}

List<WeeklyWorkoutCardViewModel> _buildWeeklyWorkoutCards(
  List<WorkoutSession> sessions,
  UserRoutine? routine,
) {
  const daysOfWeek = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  final todayKey = routineWeekdayKeyForDate(DateTime.now());
  final completedSessionsByRoutineDay =
      _latestCompletedSessionsByRoutineDayThisWeek(sessions);
  final completedRoutineDayIds = completedSessionsByRoutineDay.keys.toSet();
  final daysByWeekday = {
    for (final day in routine?.days ?? const <RoutineDayDraft>[])
      day.weekdayKey: day,
  };

  return List.generate(7, (index) {
    final weekdayKey = orderedRoutineWeekdayKeys[index];
    final routineDay = daysByWeekday[weekdayKey];
    if (routineDay == null) {
      return WeeklyWorkoutCardViewModel(
        dayName: daysOfWeek[index],
        workoutName: 'Rest Day',
        state: WeeklyWorkoutCardState.pending,
        routineDayId: null,
        completedSessionId: null,
        exerciseCount: 0,
      );
    }

    final exerciseCount = routineDay.exercises.length;
    if (completedRoutineDayIds.contains(routineDay.id)) {
      final completedSession = completedSessionsByRoutineDay[routineDay.id];
      return WeeklyWorkoutCardViewModel(
        dayName: daysOfWeek[index],
        workoutName: routineDay.title,
        state: WeeklyWorkoutCardState.completed,
        routineDayId: routineDay.id,
        completedSessionId: completedSession?.id,
        exerciseCount: exerciseCount,
      );
    }

    return WeeklyWorkoutCardViewModel(
      dayName: daysOfWeek[index],
      workoutName: routineDay.title,
      state: weekdayKey == todayKey
          ? WeeklyWorkoutCardState.current
          : WeeklyWorkoutCardState.pending,
      routineDayId: routineDay.id,
      completedSessionId: null,
      exerciseCount: exerciseCount,
    );
  });
}

Set<String> _completedRoutineDayIdsThisWeek(
  List<WorkoutSession> sessions, {
  Set<String>? allowedRoutineDayIds,
}) {
  return _latestCompletedSessionsByRoutineDayThisWeek(
    sessions,
    allowedRoutineDayIds: allowedRoutineDayIds,
  ).keys.toSet();
}

Map<String, WorkoutSession> _latestCompletedSessionsByRoutineDayThisWeek(
  List<WorkoutSession> sessions, {
  Set<String>? allowedRoutineDayIds,
}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final monday = today.subtract(Duration(days: now.weekday - 1));
  final nextMonday = monday.add(const Duration(days: 7));

  final sessionsThisWeek = sessions.where((session) {
    final completedAt = session.completedAt;
    return completedAt != null &&
        session.routineDayId != null &&
        (allowedRoutineDayIds == null ||
            allowedRoutineDayIds.contains(session.routineDayId)) &&
        !completedAt.isBefore(monday) &&
        completedAt.isBefore(nextMonday);
  }).toList()..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));

  final result = <String, WorkoutSession>{};
  for (final session in sessionsThisWeek) {
    final routineDayId = session.routineDayId!;
    result.putIfAbsent(routineDayId, () => session);
  }
  return result;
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
  }

  Future<void> pauseWorkoutTimer(String sessionId) async {
    await _repository.pauseSessionTimer(sessionId);
    final snapshot = await _repository.getActiveWorkout();
    state = snapshot == null
        ? null
        : ActiveWorkoutState(
            session: snapshot.session,
            exercises: snapshot.exercises,
            sets: snapshot.sets,
          );
  }

  Future<void> resumeWorkoutTimer(String sessionId) async {
    await _repository.resumeSessionTimer(sessionId);
    final snapshot = await _repository.getActiveWorkout();
    state = snapshot == null
        ? null
        : ActiveWorkoutState(
            session: snapshot.session,
            exercises: snapshot.exercises,
            sets: snapshot.sets,
          );
  }

  Future<void> cancelWorkout() async {
    final current = state;
    if (current == null) {
      return;
    }

    await _repository.deleteSession(current.session.id);
    state = null;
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

final activeWorkoutSnapshotProvider = StreamProvider<ActiveWorkoutSnapshot?>((
  ref,
) {
  final repository = ref.watch(workoutRepositoryProvider);
  return repository.watchActiveWorkout();
});

final workoutSessionSnapshotProvider =
    StreamProvider.family<ActiveWorkoutState?, String>((ref, sessionId) {
      final repository = ref.watch(workoutRepositoryProvider);
      return repository.watchWorkoutSnapshot(sessionId).map((snapshot) {
        if (snapshot == null) {
          return null;
        }

        return ActiveWorkoutState(
          session: snapshot.session,
          exercises: snapshot.exercises,
          sets: snapshot.sets,
        );
      });
    });

final exerciseHistoryProvider =
    StreamProvider.family<List<ExerciseHistoryEntry>, String>((
      ref,
      exerciseId,
    ) {
      final repository = ref.watch(workoutRepositoryProvider);
      return repository.watchExerciseHistory(exerciseId);
    });

final _workoutClockProvider = NotifierProvider<_WorkoutClockNotifier, DateTime>(
  _WorkoutClockNotifier.new,
);

class _WorkoutClockNotifier extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      state = DateTime.now();
    });
    ref.onDispose(() {
      _timer?.cancel();
      _timer = null;
    });
    return DateTime.now();
  }
}

typedef SessionTiming = ({
  DateTime startedAt,
  int activeDurationSeconds,
  DateTime? timerStartedAt,
  DateTime? completedAt,
});

final sessionElapsedProvider = Provider.family<Duration, SessionTiming>((
  ref,
  timing,
) {
  if (timing.completedAt != null) {
    return Duration(seconds: timing.activeDurationSeconds);
  }
  if (timing.timerStartedAt == null) {
    return Duration(seconds: timing.activeDurationSeconds);
  }
  ref.watch(_workoutClockProvider);
  return Duration(
    seconds:
        timing.activeDurationSeconds +
        DateTime.now().difference(timing.timerStartedAt!).inSeconds,
  );
});

class RestTimerState {
  const RestTimerState({
    required this.sessionId,
    required this.sessionExerciseId,
    required this.setId,
    required this.durationSeconds,
    required this.startedAt,
    this.hasAlerted = false,
  });

  final String sessionId;
  final String sessionExerciseId;
  final String setId;
  final int durationSeconds;
  final DateTime startedAt;
  final bool hasAlerted;

  DateTime get endAt => startedAt.add(Duration(seconds: durationSeconds));

  RestTimerState copyWith({
    String? sessionId,
    String? sessionExerciseId,
    String? setId,
    int? durationSeconds,
    DateTime? startedAt,
    bool? hasAlerted,
  }) {
    return RestTimerState(
      sessionId: sessionId ?? this.sessionId,
      sessionExerciseId: sessionExerciseId ?? this.sessionExerciseId,
      setId: setId ?? this.setId,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      startedAt: startedAt ?? this.startedAt,
      hasAlerted: hasAlerted ?? this.hasAlerted,
    );
  }
}

class RestTimerViewState {
  const RestTimerViewState({
    required this.sessionExerciseId,
    required this.setId,
    required this.durationSeconds,
    required this.remainingSeconds,
    required this.isFinished,
    required this.hasAlerted,
  });

  final String sessionExerciseId;
  final String setId;
  final int durationSeconds;
  final int remainingSeconds;
  final bool isFinished;
  final bool hasAlerted;

  double get progress {
    if (durationSeconds <= 0) {
      return 0;
    }
    return (remainingSeconds / durationSeconds).clamp(0.0, 1.0);
  }
}

final restTimerProvider = NotifierProvider<RestTimerNotifier, RestTimerState?>(
  RestTimerNotifier.new,
);

class RestTimerNotifier extends Notifier<RestTimerState?> {
  Timer? _completionTimer;

  @override
  RestTimerState? build() {
    ref.onDispose(() {
      _completionTimer?.cancel();
      _completionTimer = null;
    });
    return null;
  }

  void start({
    required String sessionId,
    required String sessionExerciseId,
    required String setId,
    required int durationSeconds,
  }) {
    _completionTimer?.cancel();
    if (durationSeconds <= 0) {
      state = null;
      return;
    }

    state = RestTimerState(
      sessionId: sessionId,
      sessionExerciseId: sessionExerciseId,
      setId: setId,
      durationSeconds: durationSeconds,
      startedAt: DateTime.now(),
    );

    _completionTimer = Timer(Duration(seconds: durationSeconds), () async {
      final lifecycle = ref.read(appLifecycleProvider);
      if (lifecycle == AppLifecycleState.resumed) {
        return;
      }

      final settings = await ref
          .read(notificationsRepositoryProvider)
          .getSettings();
      if (!settings.notificationsEnabled || !settings.restAlertsEnabled) {
        return;
      }

      await ref
          .read(localNotificationsServiceProvider)
          .showRestFinishedNotification();
    });
  }

  void cancel() {
    _completionTimer?.cancel();
    _completionTimer = null;
    state = null;
  }

  void cancelForSet({
    required String sessionId,
    required String sessionExerciseId,
    required String setId,
  }) {
    final current = state;
    if (current == null) {
      return;
    }
    if (current.sessionId != sessionId ||
        current.sessionExerciseId != sessionExerciseId ||
        current.setId != setId) {
      return;
    }
    _completionTimer?.cancel();
    _completionTimer = null;
    state = null;
  }

  void cancelForSession(String sessionId) {
    final current = state;
    if (current == null || current.sessionId != sessionId) {
      return;
    }
    _completionTimer?.cancel();
    _completionTimer = null;
    state = null;
  }

  void markAlerted() {
    final current = state;
    if (current == null || current.hasAlerted) {
      return;
    }
    state = current.copyWith(hasAlerted: true);
  }
}

final sessionRestTimerProvider =
    Provider.family<
      RestTimerViewState?,
      ({String sessionId, bool isCompleted})
    >((ref, params) {
      if (params.isCompleted) {
        return null;
      }

      ref.watch(_workoutClockProvider);
      final state = ref.watch(restTimerProvider);
      if (state == null || state.sessionId != params.sessionId) {
        return null;
      }

      final remaining = state.endAt.difference(DateTime.now()).inSeconds;
      final remainingSeconds = remaining > 0 ? remaining : 0;
      return RestTimerViewState(
        sessionExerciseId: state.sessionExerciseId,
        setId: state.setId,
        durationSeconds: state.durationSeconds,
        remainingSeconds: remainingSeconds,
        isFinished: remainingSeconds == 0,
        hasAlerted: state.hasAlerted,
      );
    });

enum WeeklyWorkoutCardState { completed, current, pending }

class WeeklyWorkoutCardViewModel {
  final String dayName;
  final String workoutName;
  final WeeklyWorkoutCardState state;
  final String? routineDayId;
  final String? completedSessionId;
  final int exerciseCount;

  const WeeklyWorkoutCardViewModel({
    required this.dayName,
    required this.workoutName,
    required this.state,
    required this.routineDayId,
    required this.completedSessionId,
    required this.exerciseCount,
  });

  bool get isCompleted =>
      state == WeeklyWorkoutCardState.completed && completedSessionId != null;

  bool get isEmptyRoutineDay => routineDayId != null && exerciseCount == 0;
}
