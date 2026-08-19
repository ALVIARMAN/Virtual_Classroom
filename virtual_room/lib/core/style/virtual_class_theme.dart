import 'package:flutter/material.dart';

class VirtualClassTheme {
  // Virtual Class Color Palette
  static const Color virtualClassBlue = Color(0xFF5A61C6);
  static const Color virtualClassBlueDark = Color(0xFF4B51A8);
  static const Color virtualClassPurple = Color(0xFF6264A7);
  static const Color virtualClassGreen = Color(0xFF107C10);
  static const Color virtualClassOrange = Color(0xFFD83B01);
  static const Color virtualClassRed = Color(0xFFD13438);
  static const Color virtualClassGray = Color(0xFF8A8886);
  static const Color virtualClassLightGray = Color(0xFFF3F2F1);
  static const Color virtualClassDarkGray = Color(0xFF323130);
  static const Color virtualClassBlack = Color(0xFF201F1E);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Colors.black45, virtualClassBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0F172A), // Dark Navy
      Color(0xFF1E3A8A), // Royal Blue
      Color(0xFF2563EB), // Blue
    ],
  );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: virtualClassBlue,
        brightness: Brightness.light,
        primary: virtualClassBlue,
        secondary: virtualClassPurple,
        surface: const Color(0xFFFCFCFF),
        surfaceContainerLow: const Color(0xFFF0F0F7),
        surfaceContainerHigh: const Color(0xFFE2E2E9),
        onSurface: const Color(0xFF1A1C1E),
        onSurfaceVariant: const Color(0xFF43474E),
        primaryContainer: const Color(0xFFDDE1FF),
        onPrimaryContainer: const Color(0xFF001453),
        outline: const Color(0xFF73777F),
        outlineVariant: const Color(0xFFC3C6CF),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(color: Colors.white),
        actionsIconTheme: IconThemeData(color: Colors.white),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFC3C6CF), width: 0.5),
        ),
        color: Colors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: virtualClassBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: virtualClassBlue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF0F0F7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: virtualClassBlue, width: 1),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        hintStyle: const TextStyle(color: Color(0xFF43474E)),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        titleTextStyle: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1A1C1E),
        ),
        subtitleTextStyle: TextStyle(
          fontSize: 14,
          color: Color(0xFF43474E),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: virtualClassBlue,
        brightness: Brightness.dark,
        primary: const Color(0xFFB9C3FF),
        secondary: const Color(0xFFC1C1FF),
        surface: const Color(0xFF111318),
        surfaceContainerLow: const Color(0xFF1D2024),
        surfaceContainerHigh: const Color(0xFF282A2F),
        onSurface: const Color(0xFFE2E2E9),
        onSurfaceVariant: const Color(0xFFC3C6CF),
        primaryContainer: const Color(0xFF3F4697),
        onPrimaryContainer: const Color(0xFFDDE1FF),
        outline: const Color(0xFF8D9199),
        outlineVariant: const Color(0xFF43474E),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(color: Colors.white),
        actionsIconTheme: IconThemeData(color: Colors.white),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF43474E), width: 0.5),
        ),
        color: const Color(0xFF1D2024),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFB9C3FF),
          foregroundColor: const Color(0xFF001453),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFFB9C3FF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1D2024),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: Color(0xFFB9C3FF), width: 1),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        hintStyle: const TextStyle(color: Color(0xFFC3C6CF)),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        titleTextStyle: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Color(0xFFE2E2E9),
        ),
        subtitleTextStyle: TextStyle(
          fontSize: 14,
          color: Color(0xFFC3C6CF),
        ),
      ),
    );
  }

}
