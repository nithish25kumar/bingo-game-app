import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../domain/constants/appcolors.dart';
import '../../../domain/logic/bingo_rules.dart';
import '../widgets/app_page.dart';
import '../widgets/bingo_card.dart';
import '../widgets/game_table.dart';

/// Single player Bingo rules
/// -------------------------
/// 1. You and the bot take turns. You go first.
/// 2. On your turn, tap any number on your board. That number is "called"
///    and is marked on BOTH boards.
/// 3. On its turn, the bot calls a random number from its own (hidden) board.
///    That number is marked on both boards too.
/// 4. The first to complete 5 lines (rows, columns, diagonals) wins.
///    If one called number completes 5 lines for both at once, the player
///    who called it wins.
class Gamesingle extends StatefulWidget {
  final Color selectedColor;
  final List<int> customBoard;

  const Gamesingle({
    super.key,
    required this.selectedColor,
    required this.customBoard,
  });

  @override
  State<Gamesingle> createState() => _GamesingleState();
}

class _GamesingleState extends State<Gamesingle> {
  final Random _random = Random();
  Timer? _botTimer;

  late List<int> _numbers = widget.customBoard;
  late List<int> _botNumbers = BingoRules.newBoard(_random); // never shown

  Set<int> _called = {};
  int? _lastCalled;
  bool _playerTurn = true;
  bool? _playerWon; // null while the game is on

  bool get _gameOver => _playerWon != null;

  @override
  void dispose() {
    _botTimer?.cancel();
    super.dispose();
  }

  /// Calls a number for both boards, checks for a winner, then passes the turn.
  void _callNumber(int number, {required bool byPlayer}) {
    setState(() {
      _called = {..._called, number};
      _lastCalled = number;

      final playerDone =
          BingoRules.score(_numbers, _called) == BingoRules.linesToWin;
      final botDone =
          BingoRules.score(_botNumbers, _called) == BingoRules.linesToWin;

      if (playerDone && botDone) {
        _playerWon = byPlayer; // caller wins a tie
      } else if (playerDone || botDone) {
        _playerWon = playerDone;
      }
      _playerTurn = !byPlayer;
    });

    if (_gameOver) {
      _announceResult();
    } else if (!_playerTurn) {
      _botTimer = Timer(const Duration(milliseconds: 900), _botMove);
    }
  }

  void _onTapNumber(int number) {
    if (_gameOver || !_playerTurn || _called.contains(number)) return;
    _callNumber(number, byPlayer: true);
  }

  void _botMove() {
    final options = _botNumbers.where((n) => !_called.contains(n)).toList();
    _callNumber(options[_random.nextInt(options.length)], byPlayer: false);
  }

  Future<void> _announceResult() async {
    // Close a "leave game?" question that is still open.
    Navigator.popUntil(context, (route) => route is PageRoute);
    final choice = await showResult(
      context,
      headline: _playerWon! ? 'You win!' : 'The bot wins',
      canPlayAgain: true,
    );
    if (!mounted) return;
    if (choice == ResultChoice.playAgain) {
      setState(() {
        _numbers = BingoRules.newBoard(_random);
        _botNumbers = BingoRules.newBoard(_random);
        _called = {};
        _lastCalled = null;
        _playerTurn = true;
        _playerWon = null;
      });
    } else if (choice == ResultChoice.menu) {
      _exitToMenu();
    }
  }

  Future<void> _onExit() async {
    if (_gameOver ||
        _called.isEmpty ||
        await confirmLeave(context, 'Your board will be lost.')) {
      if (mounted) _exitToMenu();
    }
  }

  void _exitToMenu() => Navigator.popUntil(context, (route) => route.isFirst);

  @override
  Widget build(BuildContext context) {
    final String status;
    if (_gameOver) {
      status = _playerWon! ? 'You win!' : 'The bot wins';
    } else {
      status = _playerTurn ? 'Your turn' : 'Bot is choosing';
    }

    final String detail;
    if (_lastCalled == null) {
      detail = 'Tap any number to call it';
    } else {
      final calledByPlayer = _called.length.isOdd; // you always go first
      detail = '${calledByPlayer ? 'You' : 'The bot'} called $_lastCalled';
    }

    return GameTable(
      color: widget.selectedColor,
      numbers: _numbers,
      called: _called,
      lastCalled: _lastCalled,
      status: status,
      detail: detail,
      onTapNumber: _onTapNumber,
      onExit: _onExit,
      rivals: PaperPanel(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.ink,
              child: Icon(Icons.smart_toy_rounded,
                  size: 20, color: AppColors.paper),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Text('Bot',
                    style: Theme.of(context).textTheme.titleMedium)),
            BingoProgress(
                score: BingoRules.score(_botNumbers, _called), ballSize: 28),
          ],
        ),
      ),
    );
  }
}
