import 'package:flutter/material.dart';

import '../widgets/board_setup.dart';
import 'gamesingle.dart';

class Gamesettingsingle extends StatelessWidget {
  const Gamesettingsingle({super.key});

  @override
  Widget build(BuildContext context) {
    return BoardSetup(
      title: 'Your board',
      actionLabel: 'Start game',
      onDone: (color, board) => Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => Gamesingle(selectedColor: color, customBoard: board),
        ),
      ),
    );
  }
}
