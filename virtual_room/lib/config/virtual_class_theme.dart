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

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: virtualClassBlue,
        brightness: Brightness.light,
        primary: virtualClassBlue,
        secondary: virtualClassPurple,
        surface: Colors.white,
        error: virtualClassRed,
        outline: virtualClassGray,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: virtualClassBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        color: Colors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: virtualClassBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: virtualClassBlue,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: virtualClassGray),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: virtualClassGray),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: virtualClassBlue, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: virtualClassBlue,
        unselectedItemColor: virtualClassGray,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: Colors.white,
        elevation: 16,
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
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
        primary: virtualClassBlue,
        secondary: virtualClassPurple,
        surface: const Color(0xFF1E1E1E),
        error: virtualClassRed,
        outline: virtualClassGray,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: virtualClassDarkGray,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        color: virtualClassDarkGray,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: virtualClassBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: virtualClassBlue,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: virtualClassDarkGray,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: virtualClassGray),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: virtualClassGray),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: virtualClassBlue, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: virtualClassDarkGray,
        selectedItemColor: virtualClassBlue,
        unselectedItemColor: virtualClassGray,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: virtualClassDarkGray,
        elevation: 16,
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
        ),
      ),
    );
  }
}
