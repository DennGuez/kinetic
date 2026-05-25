class WorkoutSession {
  final String id;
  final String userId;
  final String name;
  final String? routineDayId;
  final DateTime startedAt;
  final DateTime? completedAt;
  final String? notes;

  const WorkoutSession({
    required this.id,
    required this.userId,
    required this.name,
    this.routineDayId,
    required this.startedAt,
    this.completedAt,
    this.notes,
  });

  factory WorkoutSession.fromJson(Map<String, dynamic> json) {
    return WorkoutSession(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      name: json['name'] as String,
      routineDayId: json['routine_day_id'] as String?,
      startedAt: DateTime.parse(json['started_at'] as String),
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'user_id': userId,
      'name': name,
      'routine_day_id': routineDayId,
      'started_at': startedAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'notes': notes,
    };
  }
}
