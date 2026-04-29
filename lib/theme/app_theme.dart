import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primaryFixed,
        onPrimary: AppColors.onPrimaryFixed,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onSecondary,
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        error: AppColors.error,
        onError: AppColors.onError,
      ),
      textTheme: TextTheme(
        displayLarge: AppTypography.displayLg.copyWith(color: AppColors.onBackground),
        headlineMedium: AppTypography.headlineMd.copyWith(color: AppColors.onBackground),
        bodyLarge: AppTypography.bodyLg.copyWith(color: AppColors.onBackground),
        bodyMedium: AppTypography.bodySm.copyWith(color: AppColors.onBackground),
        labelLarge: AppTypography.labelBold.copyWith(color: AppColors.onBackground),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.topBarBackground,
        elevation: 0,
        centerTitle: false,
      ),
    );
  }
}
