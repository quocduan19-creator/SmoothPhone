import 'package:flutter/material.dart';

/// Black + Emerald premium palette.
class AppColors {
  static const background = Color(0xFF050807);
  static const surface = Color(0xFF0D1311);
  static const surfaceHigh = Color(0xFF141C19);
  static const border = Color(0xFF1E2B26);
  static const emerald = Color(0xFF10B981);
  static const emeraldBright = Color(0xFF34D399);
  static const emeraldDeep = Color(0xFF047857);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
  static const pro = Color(0xFFFBBF24);
  static const textPrimary = Color(0xFFF2F7F5);
  static const textSecondary = Color(0xFF8FA39B);
}

class AppTheme {
  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.emerald,
        secondary: AppColors.emeraldBright,
        surface: AppColors.surface,
        error: AppColors.danger,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.emerald.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.emeraldBright : AppColors.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.emeraldBright : AppColors.textSecondary,
          );
        }),
      ),
    );
  }
}
