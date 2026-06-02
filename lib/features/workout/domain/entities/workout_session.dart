class WorkoutSession {
  final String id;
  final String userId;
  final String name;
  final String? routineDayId;
  final DateTime startedAt;
  final int activeDurationSeconds;
  final DateTime? timerStartedAt;
  final DateTime? completedAt;
  final String? notes;

  const WorkoutSession({
    required this.id,
    required this.userId,
    required this.name,
    this.routineDayId,
    required this.startedAt,
    this.activeDurationSeconds = 0,
    this.timerStartedAt,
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
      activeDurationSeconds: json['active_duration_seconds'] as int? ?? 0,
      timerStartedAt: json['timer_started_at'] != null
          ? DateTime.parse(json['timer_started_at'] as String)
          : null,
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
      'active_duration_seconds': activeDurationSeconds,
      'timer_started_at': timerStartedAt?.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'notes': notes,
    };
  }
}
