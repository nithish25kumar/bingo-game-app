import 'dart:math';

/// The pure rules of the game: a 5x5 board holding 1-25, where every completed
/// row, column or diagonal earns one letter of B-I-N-G-O.
class BingoRules {
  static const int size = 5;
  static const int cellCount = size * size;
  static const int linesToWin = 5;

  /// Easily confused characters (I, O, 0, 1) are left out.
  static const String _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  /// Cell indexes of the 5 rows, 5 columns and 2 diagonals.
  static final List<List<int>> lines = [
    for (int r = 0; r < size; r++)
      [for (int c = 0; c < size; c++) r * size + c],
    for (int c = 0; c < size; c++)
      [for (int r = 0; r < size; r++) r * size + c],
    [for (int i = 0; i < size; i++) i * size + i],
    [for (int i = 0; i < size; i++) i * size + (size - 1 - i)],
  ];

  static List<int> newBoard([Random? random]) =>
      List.generate(cellCount, (i) => i + 1)..shuffle(random);

  static List<List<int>> completedLines(
          List<int> board, Iterable<int> calledNumbers) =>
      lines
          .where((line) => line.every((i) => calledNumbers.contains(board[i])))
          .toList();

  /// Letters earned so far, from 0 to 5.
  static int score(List<int> board, Iterable<int> calledNumbers) =>
      min(completedLines(board, calledNumbers).length, linesToWin);

  static String newRoomCode([Random? random]) {
    final rand = random ?? Random();
    return List.generate(6, (_) => _codeChars[rand.nextInt(_codeChars.length)])
        .join();
  }
}
