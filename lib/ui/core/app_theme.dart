import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const Color bgDarkTop = Color(0xFF220B3B);
  static const Color bgDarkMid = Color(0xFF140626);
  static const Color bgDarkBottom = Color(0xFF0B0217);

  static const Color introTop = Color(0xFF2D114D);
  static const Color introMid = Color(0xFF1B0A33);
  static const Color introBottom = Color(0xFF0F041D);

  static const Color neonCyan = Color(0xFF00F5FF);
  static const Color neonBlue = Color(0xFF028BFF);
  static const Color neonMagenta = Color(0xFFFF2A85);
  static const Color neonPink = Color(0xFFEA81FC);
  static const Color neonPurple = Color(0xFF9C27B0);
  static const Color lavenderText = Color(0xFFE0C3FC);
  static const Color subtleLavender = Color(0xFFD8C6F2);
  static const Color headerSubtitle = Color(0xFFCBB7E8);

  static const LinearGradient homeBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bgDarkTop, bgDarkMid, bgDarkBottom],
  );

  static const LinearGradient introBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [introTop, introMid, introBottom],
  );

  static ThemeData buildTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgDarkBottom,
      colorScheme: ColorScheme.fromSeed(
        seedColor: neonPink,
        brightness: Brightness.dark,
        primary: neonBlue,
        secondary: neonPink,
      ),
      fontFamily: 'Roboto',
    );
  }
}
