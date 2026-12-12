import 'package:flutter/material.dart';

/// كل ألوان وشكل التطبيق هنا بس. أي شاشة بتاخد من AppColors أو Theme.of(context)
/// عشان لو اللون اتغيّر يتغيّر في التطبيق كله مرة واحدة.
class AppColors {
  static const green = Color(0xFF1B5E3B);
  static const greenDark = Color(0xFF0F3D26);
  static const gold = Color(0xFFC9A227);
  static const goldLight = Color(0xFFE8CF7A);
  static const background = Color(0xFFF6F7F3);
  static const card = Colors.white;
  static const textMuted = Color(0xFF7A7F7A);

  /// كارت مواقيت الصلاة في الرئيسية (كحلي ودهبي زي التصميم اللي صاحب المشروع اختاره)
  static const navy = Color(0xFF1F2D47);
  static const navyDark = Color(0xFF16213A);
  static const sand = Color(0xFFF6E7B8);
}

const double cardRadius = 28;

/// خط المصحف (assets/fonts/AmiriQuran-Regular.ttf)
const quranFont = 'AmiriQuran';

/// خط الأذكار والأحاديث (assets/fonts/Amiri-*.ttf)
const dhikrFont = 'Amiri';

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.green,
    brightness: brightness,
    primary: dark ? AppColors.goldLight : AppColors.green,
    secondary: AppColors.gold,
    surface: dark ? const Color(0xFF121714) : AppColors.background,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      centerTitle: true,
      backgroundColor: scheme.surface,
      foregroundColor: dark ? Colors.white : AppColors.greenDark,
      elevation: 0,
    ),
    tabBarTheme: TabBarThemeData(
      indicatorColor: AppColors.gold,
      labelColor: dark ? AppColors.goldLight : AppColors.greenDark,
      unselectedLabelColor: AppColors.textMuted,
    ),
    cardTheme: CardThemeData(
      color: dark ? const Color(0xFF1C2420) : AppColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );
}
