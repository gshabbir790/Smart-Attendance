import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF0F1F3D);
  static const indigo = Color(0xFF2B4C9B);
  static const teal = Color(0xFF0EA5A4);
  static const gold = Color(0xFFF5B942);
  static const present = Color(0xFF16A34A);
  static const absent = Color(0xFFE11D48);
  static const leave = Color(0xFFF59E0B);
  static const bgLight = Color(0xFFF3F5FA);
  static const bgDark = Color(0xFF0B1220);
  static const hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F1F3D), Color(0xFF2B4C9B)],
  );
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.indigo, brightness: b);
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? AppColors.bgDark : AppColors.bgLight,
  );
  return base;
}
