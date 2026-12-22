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
}
