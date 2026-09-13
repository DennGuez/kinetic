import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/providers/supabase_provider.dart';
import '../features/auth/presentation/pages/welcome_page.dart';
import '../features/auth/presentation/screens/auth_callback_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/signup_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/notifications/presentation/screens/notifications_inbox_screen.dart';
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

CustomTransitionPage<void> _buildFadePage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 180),
    reverseTransitionDuration: const Duration(milliseconds: 140),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return FadeTransition(opacity: curved, child: child);
    },
  );
}

CustomTransitionPage<void> _buildDetailPage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 240),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final fade = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final slide = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return FadeTransition(
        opacity: fade,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.03, 0),
            end: Offset.zero,
          ).animate(slide),
          child: child,
        ),
      );
    },
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final supabase = ref.watch(supabaseProvider);
  final authStateListenable = GoRouterRefreshStream(
    initialUser: supabase.auth.currentUser,
    stream: supabase.auth.onAuthStateChange,
  );

  return GoRouter(
    initialLocation: supabase.auth.currentUser == null ? '/welcome' : '/home',
    refreshListenable: authStateListenable,
    redirect: (context, state) {
      final user = authStateListenable.currentUser;
      final isAuthScreen =
          state.matchedLocation == '/welcome' ||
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
        pageBuilder: (context, state) =>
            _buildFadePage(state: state, child: const AuthCallbackScreen()),
      ),
      GoRoute(
        path: '/',
        pageBuilder: (context, state) =>
            _buildFadePage(state: state, child: const WelcomePage()),
      ),
      GoRoute(
        path: '/welcome',
        pageBuilder: (context, state) =>
            _buildFadePage(state: state, child: const WelcomePage()),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) =>
            _buildFadePage(state: state, child: const LoginScreen()),
      ),
      GoRoute(
        path: '/signup',
        pageBuilder: (context, state) =>
            _buildFadePage(state: state, child: const SignUpScreen()),
      ),
      GoRoute(
        path: '/home',
        pageBuilder: (context, state) =>
            _buildFadePage(state: state, child: const HomeScreen()),
      ),
      GoRoute(
        path: '/stats',
        pageBuilder: (context, state) =>
            _buildFadePage(state: state, child: const StatsScreen()),
      ),
      GoRoute(
        path: '/routines',
        pageBuilder: (context, state) =>
            _buildFadePage(state: state, child: const EditRoutineScreen()),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (context, state) =>
            _buildFadePage(state: state, child: const SettingsScreen()),
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (context, state) => _buildDetailPage(
          state: state,
          child: const NotificationsInboxScreen(),
        ),
      ),
      GoRoute(
        path: '/workout-detail',
        pageBuilder: (context, state) => _buildDetailPage(
          state: state,
          child: WorkoutDetailScreen(
            sessionId: state.uri.queryParameters['sessionId'],
          ),
        ),
      ),
      GoRoute(
        path: '/edit-routine',
        pageBuilder: (context, state) =>
            _buildDetailPage(state: state, child: const EditRoutineScreen()),
      ),
      GoRoute(
        path: '/exercise-history',
        pageBuilder: (context, state) => _buildDetailPage(
          state: state,
          child: RoutinesScreen(
            exerciseId: state.uri.queryParameters['exerciseId'],
            exerciseName: state.uri.queryParameters['exerciseName'],
          ),
        ),
      ),
    ],
  );
});
