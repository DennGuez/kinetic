import '../core/utils/app_logger.dart';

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
      AppLogger.warning(
        'SUPABASE_URL or SUPABASE_ANON_KEY is empty. '
        'Run the app with --dart-define-from-file=.env.',
      );
      throw StateError(
        'Missing required environment variables SUPABASE_URL or SUPABASE_ANON_KEY. '
        'Build the application with --dart-define-from-file=.env',
      );
    }
  }
}
