import 'package:flutter/foundation.dart';

/// Environment configuration for the application.
/// 
/// Reads configuration keys from compilation environment variables
/// populated via `--dart-define-from-file=.env`.
class AppEnv {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// Validates that all required environment variables are set.
  static void validate() {
    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      if (kDebugMode) {
        print(
          '⚠️ WARNING: SUPABASE_URL or SUPABASE_ANON_KEY is empty.\n'
          'Please ensure you run the app using:\n'
          'flutter run --dart-define-from-file=.env\n'
        );
      } else {
        throw StateError(
          'Missing required environment variables SUPABASE_URL or SUPABASE_ANON_KEY. '
          'Build the application with --dart-define-from-file=.env'
        );
      }
    }
  }
}
