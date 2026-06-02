import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../local/app_database.dart';
import 'database_provider.dart';
import 'supabase_provider.dart';
import 'sync_provider.dart';
import '../sync/sync_service.dart';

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
  final syncService = ref.watch(syncServiceProvider);
  return SessionController(supabase, database, syncService);
});

class SessionController {
  SessionController(this._supabase, this._database, this._syncService);

  final SupabaseClient _supabase;
  final AppDatabase _database;
  final SyncService _syncService;

  Future<void> signOut() async {
    final user = _supabase.auth.currentUser;
    if (user != null) {
      await _syncService.pushLocalToRemote(user.id);
    }

    await _supabase.auth.signOut();
    await _database.clearUserData();
  }
}
