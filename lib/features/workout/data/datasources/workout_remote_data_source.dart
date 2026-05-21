import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/exercise.dart';
import '../../domain/entities/session_exercise.dart';
import '../../domain/entities/workout_session.dart';
import '../../domain/entities/workout_set.dart';

class WorkoutRemoteDataSource {
  WorkoutRemoteDataSource(this._supabase);

  final SupabaseClient _supabase;

  Future<List<Exercise>> getExercises() async {
    final response = await _supabase
        .from('exercises')
        .select()
        .order('name', ascending: true);

    return (response as List)
        .map((json) => Exercise.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<List<WorkoutSession>> getWorkoutSessions() async {
    final response = await _supabase
        .from('sessions')
        .select()
        .order('started_at', ascending: false);

    return (response as List)
        .map((json) => WorkoutSession.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<WorkoutSession> startSession({required String name}) async {
    final response = await _supabase
        .from('sessions')
        .insert({
          'name': name,
          'started_at': DateTime.now().toIso8601String(),
        })
        .select()
        .single();

    return WorkoutSession.fromJson(response);
  }

  Future<WorkoutSession> completeSession(
    String sessionId, {
    String? notes,
  }) async {
    final response = await _supabase
        .from('sessions')
        .update({
          'completed_at': DateTime.now().toIso8601String(),
          'notes': notes,
        })
        .eq('id', sessionId)
        .select()
        .single();

    return WorkoutSession.fromJson(response);
  }

  Future<void> deleteSession(String sessionId) {
    return _supabase.from('sessions').delete().eq('id', sessionId);
  }

  Future<SessionExercise> addExerciseToSession({
    required String sessionId,
    required String exerciseId,
    required int sequenceOrder,
  }) async {
    final response = await _supabase
        .from('session_exercises')
        .insert({
          'session_id': sessionId,
          'exercise_id': exerciseId,
          'sequence_order': sequenceOrder,
        })
        .select('*, exercises(*)')
        .single();

    return SessionExercise.fromJson(response);
  }

  Future<WorkoutSet> addSet({
    required String sessionExerciseId,
    required double weight,
    required int reps,
    required int sequenceOrder,
  }) async {
    final response = await _supabase
        .from('sets')
        .insert({
          'session_exercise_id': sessionExerciseId,
          'weight': weight,
          'reps': reps,
          'sequence_order': sequenceOrder,
        })
        .select()
        .single();

    return WorkoutSet.fromJson(response);
  }

  Future<WorkoutSet> updateSet(WorkoutSet set) async {
    final response = await _supabase
        .from('sets')
        .update({
          'weight': set.weight,
          'reps': set.reps,
          'is_completed': set.isCompleted,
          'sequence_order': set.sequenceOrder,
        })
        .eq('id', set.id)
        .select()
        .single();

    return WorkoutSet.fromJson(response);
  }

  Future<void> deleteSet(String setId) {
    return _supabase.from('sets').delete().eq('id', setId);
  }
}
