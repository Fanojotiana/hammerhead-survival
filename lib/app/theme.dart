import 'package:flutter/material.dart';

class OceanTheme {
  static const Color deepBlue = Color(0xFF0D1B2A);
  static const Color midBlue = Color(0xFF1B2A4A);
  static const Color lightBlue = Color(0xFF2D4A6B);
  static const Color coralRed = Color(0xFFE53935);
  static const Color coralDark = Color(0xFFB71C1C);
  static const Color sunnyYellow = Color(0xFFFDD835);
  static const Color sunnyDark = Color(0xFFF9A825);
  static const Color lagoonBlue = Color(0xFF29B6F6);
  static const Color lagoonDark = Color(0xFF0277BD);
  static const Color foamWhite = Color(0xFFF5F5F5);
  static const Color foamLight = Color(0xFFFFFFFF);
  static const Color abyssBlack = Color(0xFF000814);

  static const LinearGradient oceanGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [deepBlue, midBlue, abyssBlack],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [lagoonBlue, Color(0xFF0288D1)],
  );

  static const LinearGradient buttonGradientSecondary = LinearGradient(
    colors: [midBlue, lightBlue],
  );

  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: deepBlue,
    fontFamily: 'Roboto',
    colorScheme: const ColorScheme.dark(
      primary: lagoonBlue,
      secondary: coralRed,
      surface: midBlue,
      onSurface: foamWhite,
      error: coralRed,
      onError: foamWhite,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: foamWhite,
        letterSpacing: 1.2,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: lagoonBlue,
        foregroundColor: foamWhite,
        minimumSize: const Size(200, 56),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        elevation: 4,
        shadowColor: lagoonBlue.withValues(alpha: 0.4),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: lagoonBlue,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: foamWhite,
        side: const BorderSide(color: lagoonBlue, width: 2),
        minimumSize: const Size(200, 56),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: midBlue.withValues(alpha: 0.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: lagoonBlue, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: sunnyYellow, width: 2),
      ),
      labelStyle: const TextStyle(color: foamWhite),
      hintStyle: TextStyle(color: foamWhite.withValues(alpha: 0.5)),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: lagoonBlue,
      inactiveTrackColor: lagoonBlue.withValues(alpha: 0.3),
      thumbColor: lagoonBlue,
      overlayColor: lagoonBlue.withValues(alpha: 0.2),
      valueIndicatorColor: lagoonBlue,
      valueIndicatorTextStyle: const TextStyle(color: foamWhite),
    ),
  );
}
