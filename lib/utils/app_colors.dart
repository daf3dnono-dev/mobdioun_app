import 'package:flutter/material.dart';

class AppColors {
  static Color darkBrown = const Color(0xFF3D1F1A);
  static Color mediumBrown = const Color(0xFF6B3A2E);
  static Color copper = const Color(0xFFA8673D);
  static Color darkBeige = const Color(0xFFC89B6F);
  static Color lightBeige = const Color(0xFFE8D5B7);
  static Color cream = const Color(0xFFF5EEE0);
  static Color paperWhite = const Color(0xFFFAF6EE);
  static Color error = const Color(0xFFB00020);

  static bool isDark = false;

  /// لون النص/الأيقونة فوق الأزرار الملوّنة (نحاسي/أحمر): أبيض في الفاتح وداكن في الداكن
  static Color get onAccent => isDark ? const Color(0xFF171210) : Colors.white;

  /// يبدّل لوحة الألوان. النظام معكوس دلالياً: الأغمق نصّاً في الفاتح يصير الأفتح في الداكن.
  static void apply(bool dark) {
    isDark = dark;
    if (dark) {
      darkBrown = const Color(0xFFEADBC4);
      mediumBrown = const Color(0xFFBFA58C);
      copper = const Color(0xFFD99A66);
      darkBeige = const Color(0xFF8A6A4A);
      lightBeige = const Color(0xFF2A1E19);
      cream = const Color(0xFF261C17);
      paperWhite = const Color(0xFF171210);
      error = const Color(0xFFFF6B6B);
    } else {
      darkBrown = const Color(0xFF3D1F1A);
      mediumBrown = const Color(0xFF6B3A2E);
      copper = const Color(0xFFA8673D);
      darkBeige = const Color(0xFFC89B6F);
      lightBeige = const Color(0xFFE8D5B7);
      cream = const Color(0xFFF5EEE0);
      paperWhite = const Color(0xFFFAF6EE);
      error = const Color(0xFFB00020);
    }
  }
}

class AppConstants {
  static const String baseUrl = 'https://kuzan.duckdns.org';
  static const String apiUrl = '$baseUrl/api/v1';
}
