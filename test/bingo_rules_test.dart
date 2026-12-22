import 'package:bingo/domain/logic/bingo_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final board = List.generate(25, (i) => i + 1);

  test('there are 12 lines of 5 different cells', () {
    expect(BingoRules.lines, hasLength(12));
    for (final line in BingoRules.lines) {
      expect(line.toSet(), hasLength(5));
    }
  });

  test('counts rows, columns and both diagonals', () {
    expect(BingoRules.score(board, [1, 2, 3, 4]), 0);
    expect(BingoRules.score(board, [1, 2, 3, 4, 5]), 1);
    expect(BingoRules.score(board, [1, 6, 11, 16, 21]), 1);
    expect(BingoRules.score(board, [1, 7, 13, 19, 25]), 1);
    expect(BingoRules.score(board, [5, 9, 13, 17, 21]), 1);
    expect(BingoRules.score(board, [1, 2, 3, 4, 5, 6, 11, 16, 21]), 2);
  });

  test('the score never passes five letters', () {
    expect(BingoRules.score(board, board), 5);
  });

  test('a new board holds each number from 1 to 25 once', () {
    expect(BingoRules.newBoard()..sort(), board);
  });

  test('room codes have 6 characters and no look-alikes', () {
    for (var i = 0; i < 200; i++) {
      expect(BingoRules.newRoomCode(), matches(RegExp(r'^[A-HJ-NP-Z2-9]{6}$')));
    }
  });
}
