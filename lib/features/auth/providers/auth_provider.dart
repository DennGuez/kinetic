import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../providers/supabase_provider.dart';

final authStateProvider = StreamProvider<AuthState>((ref) {
  final supabase = ref.watch(supabaseProvider);
  return supabase.auth.onAuthStateChange;
});

final currentUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateProvider).value;
  final supabase = ref.watch(supabaseProvider);
  return authState?.session?.user ?? supabase.auth.currentUser;
});

final authServiceProvider = Provider<AuthService>((ref) {
  final supabase = ref.watch(supabaseProvider);
  return AuthService(supabase);
});

class AuthService {
  final SupabaseClient _supabase;

  AuthService(this._supabase);

  Future<void> signInWithGoogle() async {
    await _supabase.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'io.supabase.kinetic://login-callback/',
      authScreenLaunchMode: LaunchMode.inAppBrowserView,
    );
  }

  Future<void> signInWithFacebook() async {
    await _supabase.auth.signInWithOAuth(
      OAuthProvider.facebook,
      redirectTo: 'io.supabase.kinetic://login-callback/',
      authScreenLaunchMode: LaunchMode.inAppBrowserView,
    );
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }
}
