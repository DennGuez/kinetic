import 'exercise.dart';

class SessionExercise {
  final String id;
  final String sessionId;
  final String exerciseId;
  final String? notes;
  final int sequenceOrder;
  final Exercise? exercise;

  const SessionExercise({
    required this.id,
    required this.sessionId,
    required this.exerciseId,
    this.notes,
    required this.sequenceOrder,
    this.exercise,
  });

  factory SessionExercise.fromJson(Map<String, dynamic> json) {
    return SessionExercise(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      exerciseId: json['exercise_id'] as String,
      notes: json['notes'] as String?,
      sequenceOrder: json['sequence_order'] as int? ?? 0,
      exercise: json['exercises'] != null
          ? Exercise.fromJson(json['exercises'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'session_id': sessionId,
      'exercise_id': exerciseId,
      'notes': notes,
      'sequence_order': sequenceOrder,
    };
  }
}
