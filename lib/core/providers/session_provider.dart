import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  return SessionController(supabase);
});

class SessionController {
  SessionController(this._supabase);

  final SupabaseClient _supabase;

  Future<void> signOut() {
    return _supabase.auth.signOut();
  }
}
