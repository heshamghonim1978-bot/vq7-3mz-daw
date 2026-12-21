import 'package:flutter/material.dart';

class AppColors {
  static const seed = Color(0xFF0E4D45);
  static const gold = Color(0xFFC9A227);
  static const parchment = Color(0xFFF7F3E8);
  static const nightPaper = Color(0xFF141A18);
}

class AppTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.seed,
        primary: AppColors.seed,
        secondary: AppColors.gold,
        surface: AppColors.parchment,
      ),
      scaffoldBackgroundColor: AppColors.parchment,
      fontFamilyFallback: const ['Noto Naskh Arabic', 'Noto Sans Arabic'],
    );
    return base.copyWith(
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.seed,
        ),
      ),
      cardTheme: base.cardTheme.copyWith(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.seed.withValues(alpha: 0.12),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.seed,
        brightness: Brightness.dark,
        secondary: AppColors.gold,
        surface: AppColors.nightPaper,
      ),
      scaffoldBackgroundColor: AppColors.nightPaper,
      fontFamilyFallback: const ['Noto Naskh Arabic', 'Noto Sans Arabic'],
    );
    return base.copyWith(
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: base.cardTheme.copyWith(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }
}

/// نمط نص المصحف: خط نسخي كبير وتباعد أسطر مريح للقراءة الطويلة.
class QuranTextStyle {
  static TextStyle of(BuildContext context, {double size = 26, bool night = false}) {
    return TextStyle(
      fontSize: size,
      height: 2.1,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
      color: night ? const Color(0xFFEDE7D9) : const Color(0xFF1C2321),
      fontFamilyFallback: const ['Noto Naskh Arabic', 'Amiri', 'Noto Sans Arabic'],
    );
  }
}
