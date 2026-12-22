import 'package:flutter/material.dart';
import 'appcolors.dart';

class Appthemes {
  static final ThemeData theme = ThemeData(
    fontFamily: 'Poppins',
    scaffoldBackgroundColor: AppColors.marigold,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.balls.first,
      primary: AppColors.ink,
      onPrimary: AppColors.paper,
      surface: AppColors.paper,
      onSurface: AppColors.ink,
      error: AppColors.error,
    ),
    textTheme: const TextTheme(
      displaySmall:
          TextStyle(fontSize: 34, height: 1.15, fontWeight: FontWeight.w700),
      headlineSmall:
          TextStyle(fontSize: 24, height: 1.25, fontWeight: FontWeight.w700),
      titleMedium:
          TextStyle(fontSize: 17, height: 1.35, fontWeight: FontWeight.w700),
      bodyLarge: TextStyle(fontSize: 16, height: 1.5),
      bodyMedium: TextStyle(fontSize: 14, height: 1.5),
    ).apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        shape: _buttonShape,
        textStyle: _buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: AppColors.ink, width: 1.5),
        shape: _buttonShape,
        textStyle: _buttonText,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: TextStyle(
          fontFamily: 'Poppins', fontSize: 14, color: AppColors.paper),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.paper,
      border: _inputBorder(AppColors.rule, 1.5),
      enabledBorder: _inputBorder(AppColors.rule, 1.5),
      focusedBorder: _inputBorder(AppColors.ink, 2),
      errorBorder: _inputBorder(AppColors.error, 1.5),
      focusedErrorBorder: _inputBorder(AppColors.error, 2),
    ),
  );

  static final _buttonShape =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  static const _buttonText = TextStyle(
      fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w700);

  static OutlineInputBorder _inputBorder(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
}
