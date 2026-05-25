import 'exercise.dart';
import 'workout_set.dart';

class SessionExercise {
  final String id;
  final String sessionId;
  final String exerciseId;
  final String? sourceRoutineDayExerciseId;
  final int targetSets;
  final String targetReps;
  final double? targetWeightKg;
  final int? restSeconds;
  final String? notes;
  final int sequenceOrder;
  final Exercise? exercise;
  final WorkoutSet? previousBestSet;
  final bool isCompleted;

  const SessionExercise({
    required this.id,
    required this.sessionId,
    required this.exerciseId,
    this.sourceRoutineDayExerciseId,
    required this.targetSets,
    required this.targetReps,
    this.targetWeightKg,
    this.restSeconds,
    this.notes,
    required this.sequenceOrder,
    this.exercise,
    this.previousBestSet,
    required this.isCompleted,
  });

  factory SessionExercise.fromJson(Map<String, dynamic> json) {
    return SessionExercise(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      exerciseId: json['exercise_id'] as String,
      sourceRoutineDayExerciseId:
          json['source_routine_day_exercise_id'] as String?,
      targetSets: json['target_sets'] as int? ?? 0,
      targetReps: json['target_reps'] as String? ?? '',
      targetWeightKg: (json['target_weight_kg'] as num?)?.toDouble(),
      restSeconds: json['rest_seconds'] as int?,
      notes: json['notes'] as String?,
      sequenceOrder: json['sequence_order'] as int? ?? 0,
      exercise: json['exercises'] != null
          ? Exercise.fromJson(json['exercises'] as Map<String, dynamic>)
          : null,
      previousBestSet: null,
      isCompleted: false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'session_id': sessionId,
      'exercise_id': exerciseId,
      'source_routine_day_exercise_id': sourceRoutineDayExerciseId,
      'target_sets': targetSets,
      'target_reps': targetReps,
      'target_weight_kg': targetWeightKg,
      'rest_seconds': restSeconds,
      'notes': notes,
      'sequence_order': sequenceOrder,
    };
  }
}
