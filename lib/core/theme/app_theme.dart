import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  static const _lightFocusColor = Colors.white;
  static final _darkFocusColor = Colors.white.withAlpha(31);

  static ThemeData get light => _buildTheme(
        _lightColorScheme,
        _lightFocusColor,
        Brightness.light,
      );

  static ThemeData get dark => _buildTheme(
        _darkColorScheme,
        _darkFocusColor,
        Brightness.dark,
      );

  static ThemeData _buildTheme(
    ColorScheme colorScheme,
    Color focusColor,
    Brightness brightness,
  ) {
    return ThemeData(
      colorScheme: colorScheme,
      canvasColor: colorScheme.surface,
      scaffoldBackgroundColor: Colors.white,
      highlightColor: Colors.transparent,
      focusColor: focusColor,
      fontFamily: 'Raleway',
      brightness: brightness,
    );
  }

  static const _lightColorScheme = ColorScheme(
    primary: Colors.white,
    onPrimary: Colors.black,
    secondary: AppColors.red,
    onSecondary: Colors.black,
    error: AppColors.error,
    onError: Colors.white,
    surface: Colors.white,
    onSurface: Color(0xFF241E30),
    brightness: Brightness.light,
    tertiary: Color.fromARGB(255, 30, 27, 27),
  );

  static const _darkColorScheme = ColorScheme(
    primary: Colors.black,
    onPrimary: AppColors.red,
    secondary: Colors.grey,
    onSecondary: AppColors.red,
    surface: Colors.black,
    error: Color.fromARGB(255, 143, 57, 47),
    onError: Colors.white,
    onSurface: Colors.white,
    brightness: Brightness.dark,
    tertiary: Color.fromARGB(255, 30, 27, 27),
  );
}
