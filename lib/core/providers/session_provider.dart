import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../local/app_database.dart';
import 'database_provider.dart';
import 'supabase_provider.dart';

final authStateProvider = StreamProvider<AuthState>((ref) {
  final supabase = ref.watch(supabaseProvider);
  return supabase.auth.onAuthStateChange;
});

final currentUserProvider = Provider<User?>((ref) {
  ref.watch(authStateProvider);
  final supabase = ref.watch(supabaseProvider);
  return supabase.auth.currentUser;
});

final sessionControllerProvider = Provider<SessionController>((ref) {
  final supabase = ref.watch(supabaseProvider);
  final database = ref.watch(appDatabaseProvider);
  return SessionController(supabase, database);
});

class SessionController {
  SessionController(this._supabase, this._database);

  final SupabaseClient _supabase;
  final AppDatabase _database;

  Future<void> signOut() async {
    await _database.clearUserData();
    await _supabase.auth.signOut();
  }
}
