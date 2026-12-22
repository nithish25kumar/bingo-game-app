import 'package:flutter/material.dart';

class AppColors {
  /// Backdrop of the menu screens.
  static const Color marigold = Color(0xFFFFC02E);
  static const Color paper = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF1B1A38);
  static const Color inkSoft = Color(0xFF5E5F7D);
  static const Color rule = Color(0xFFD5D9E6);
  static const Color error = Color(0xFFB3261E);

  /// One colour per letter of B-I-N-G-O.
  static const List<Color> balls = [
    Color(0xFF6D1FF0),
    Color(0xFFE23E4C),
    Color(0xFFB85400),
    Color(0xFF2070BE),
    Color(0xFF12805A),
  ];

  /// Ink colours a player can pick. White text is readable on all of them.
  static const Map<String, Color> daubers = {
    'Violet': Color(0xFF6D1FF0),
    'Red': Color(0xFFD12F3E),
    'Orange': Color(0xFFB85400),
    'Blue': Color(0xFF2070BE),
    'Green': Color(0xFF12805A),
  };

  // Used by the old screens until they are redesigned.
  // Scaffold background (game screen)
  static const Color backgroundLight = Color(0xFFF2F9F1); // soft greenish-white
  static const Color backgroundDark = Color(0xFF1B1B2F); // dark navy

  // Game board cells
  static const Color cellLight = Color(0xFFDAF5FF); // light blue
  static const Color cellDark = Color(0xFF3A4750); // gray-blue

  // Selected number highlight
  static const Color selectedLight = Color(0xFFFFD54F); // amber
  static const Color selectedDark = Color(0xFFFFB300); // dark amber

  // Number text
  static const Color numberTextLight = Color(0xFF0D1B2A); // dark blue
  static const Color numberTextDark = Color(0xFFFFFFFF); // white

  // Button colors
  static const Color buttonLight = Colors.redAccent;
  static const Color buttonLight1 = Colors.blueAccent;

  static const Color buttonDark = Color(0xFF81C784); // light green

  // Hint or inactive text
  static const Color hintLight = Color(0xFF90A4AE); // blue-grey
  static const Color hintDark = Color(0xFFB0BEC5); // lighter blue-grey

  // TextField background
  static const Color textFieldLight = Color(0xFFFFFFFF);
  static const Color textFieldDark = Color(0xFF263238);

  // Icon colors
  static const Color iconLight = Color(0xFF37474F);
  static const Color iconDark = Color(0xFFECEFF1);

  // Bottom nav or footer
  static const Color bottomBarLight = Color(0xFFE0F2F1);
  static const Color bottomBarDark = Color(0xFF102027);
}
