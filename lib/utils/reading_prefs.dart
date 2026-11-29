import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// إعدادات وضع القراءة المريح: حجم الخط، تباعد الأسطر، الخلفية، ونوع الخط.
class ReadingPrefs {
  double fontSize = 17;
  double lineHeight = 1.9;
  int theme = 0; // 0 عادي، 1 ورقي، 2 ليلي
  bool serif = false; // خط أميري للقراءة الأدبية

  static const _themes = [
    [Color(0xFFFFFFFF), Color(0xFF3E2C23)],
    [Color(0xFFF4ECD8), Color(0xFF4A3B2A)],
    [Color(0xFF1E1B18), Color(0xFFE8E0D2)],
  ];

  // في الوضع الداكن للتطبيق يتحوّل "العادي" تلقائياً إلى الليلي
  int get _eff => (theme == 0 && AppColors.isDark) ? 2 : theme;
  Color get background => _themes[_eff][0];
  Color get textColor => _themes[_eff][1];
  bool get isPlain => _eff == 0;

  TextStyle bodyStyle() {
    final base = serif ? GoogleFonts.amiri : GoogleFonts.cairo;
    return base(fontSize: serif ? fontSize + 2 : fontSize, color: textColor, height: lineHeight);
  }

  TextStyle titleStyle() =>
      GoogleFonts.amiri(fontSize: fontSize + 8, fontWeight: FontWeight.w900, color: textColor);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    fontSize = p.getDouble('read_font') ?? 17;
    lineHeight = p.getDouble('read_height') ?? 1.9;
    theme = p.getInt('read_theme') ?? 0;
    serif = p.getBool('read_serif') ?? false;
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble('read_font', fontSize);
    await p.setDouble('read_height', lineHeight);
    await p.setInt('read_theme', theme);
    await p.setBool('read_serif', serif);
  }
}
