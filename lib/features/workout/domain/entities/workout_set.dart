class WorkoutSet {
  final String id;
  final String sessionExerciseId;
  final double weight;
  final int reps;
  final bool isCompleted;
  final int sequenceOrder;
  final DateTime createdAt;

  const WorkoutSet({
    required this.id,
    required this.sessionExerciseId,
    required this.weight,
    required this.reps,
    required this.isCompleted,
    required this.sequenceOrder,
    required this.createdAt,
  });

  factory WorkoutSet.fromJson(Map<String, dynamic> json) {
    return WorkoutSet(
      id: json['id'] as String,
      sessionExerciseId: json['session_exercise_id'] as String,
      weight: (json['weight'] as num).toDouble(),
      reps: json['reps'] as int,
      isCompleted: json['is_completed'] as bool? ?? false,
      sequenceOrder: json['sequence_order'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  WorkoutSet copyWith({
    String? id,
    String? sessionExerciseId,
    double? weight,
    int? reps,
    bool? isCompleted,
    int? sequenceOrder,
    DateTime? createdAt,
  }) {
    return WorkoutSet(
      id: id ?? this.id,
      sessionExerciseId: sessionExerciseId ?? this.sessionExerciseId,
      weight: weight ?? this.weight,
      reps: reps ?? this.reps,
      isCompleted: isCompleted ?? this.isCompleted,
      sequenceOrder: sequenceOrder ?? this.sequenceOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'session_exercise_id': sessionExerciseId,
      'weight': weight,
      'reps': reps,
      'is_completed': isCompleted,
      'sequence_order': sequenceOrder,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
