import 'package:flutter/material.dart';

/// All colors and component styles live here, so screens stay simple.
class AppColors {
  static const navy = Color(0xFF0E1726);
  static const charcoal = Color(0xFF1C2333);
  static const amber = Color(0xFFFFB547);
  static const text = Color(0xFFF2F4F8);
  static const muted = Color(0xFF9AA5B8);
}

class AppTheme {
  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.amber,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.amber,
      onPrimary: AppColors.navy,
      surface: AppColors.navy,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.muted,
    );

    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.navy,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.navy,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.charcoal,
        shape: rounded,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.charcoal,
        indicatorColor: AppColors.amber.withValues(alpha: 0.22),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: rounded,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.charcoal,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
