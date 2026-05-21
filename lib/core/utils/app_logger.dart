import 'package:flutter/foundation.dart';

class AppLogger {
  const AppLogger._();

  static void warning(String message) {
    debugPrint('WARNING: $message');
  }
}
