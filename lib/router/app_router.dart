import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/providers/supabase_provider.dart';
import '../features/auth/presentation/pages/welcome_page.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/signup_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/routines/presentation/screens/routines_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/stats/presentation/screens/stats_screen.dart';
import '../features/workout/presentation/screens/edit_routine_screen.dart';
import '../features/workout/presentation/screens/workout_detail_screen.dart';

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream({
    required User? initialUser,
    required Stream<AuthState> stream,
  }) : _currentUser = initialUser {
    _subscription = stream.asBroadcastStream().listen((authState) {
      _currentUser = authState.session?.user;
      notifyListeners();
    });
  }

  User? _currentUser;
  late final StreamSubscription<dynamic> _subscription;

  User? get currentUser => _currentUser;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final supabase = ref.watch(supabaseProvider);
  final authStateListenable = GoRouterRefreshStream(
    initialUser: supabase.auth.currentUser,
    stream: supabase.auth.onAuthStateChange,
  );

  return GoRouter(
    initialLocation: '/welcome',
    refreshListenable: authStateListenable,
    redirect: (context, state) {
      final user = authStateListenable.currentUser;
      final isAuthScreen = state.matchedLocation == '/welcome' ||
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/signup' ||
          state.matchedLocation == '/' ||
          state.uri.path.startsWith('/login-callback');

      if (user != null && isAuthScreen) {
        return '/home';
      }

      if (user == null && !isAuthScreen) {
        return '/welcome';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login-callback',
        builder: (context, state) => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const WelcomePage(),
      ),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomePage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/stats',
        builder: (context, state) => const StatsScreen(),
      ),
      GoRoute(
        path: '/routines',
        builder: (context, state) => const EditRoutineScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/workout-detail',
        builder: (context, state) => const WorkoutDetailScreen(),
      ),
      GoRoute(
        path: '/edit-routine',
        builder: (context, state) => const EditRoutineScreen(),
      ),
      GoRoute(
        path: '/exercise-history',
        builder: (context, state) => const RoutinesScreen(),
      ),
    ],
  );
});
