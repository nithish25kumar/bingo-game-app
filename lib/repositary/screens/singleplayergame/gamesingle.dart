import 'dart:math';

import 'package:bingo/repositary/screens/widgets/uihelper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Adjust this path to wherever your Selectmode file lives.
import '../selectmode/selectmode.dart';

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
  final int selectedTimer;
  final List<int> customBoard;

  const Gamesingle({
    super.key,
    required this.selectedColor,
    required this.selectedTimer,
    required this.customBoard,
  });

  @override
  State<Gamesingle> createState() => _GamesingleState();
}

class _GamesingleState extends State<Gamesingle> {
  final User? user = FirebaseAuth.instance.currentUser;
  final Random _random = Random();

  late final List<int> numbers; // your board
  late final List<int> botNumbers; // bot's board (never shown)

  final Set<int> calledNumbers = {};
  int? lastCalled;
  bool lastCalledByPlayer = true;

  bool playerTurn = true;
  bool gameOver = false;

  int completedLines = 0;
  int botCompletedLines = 0;
  List<bool> bingoStrike = List.filled(5, false);
  List<bool> botBingoStrike = List.filled(5, false);

  bool showResult = false;
  bool showexit = false;
  String winner = "";

  @override
  void initState() {
    super.initState();
    numbers = widget.customBoard;
    botNumbers = List<int>.from(numbers)..shuffle(_random);
  }

  // ---------------------------------------------------------- Game logic

  int _calculateLines(List<int> board) {
    final cells = board.map(calledNumbers.contains).toList();
    int lineCount = 0;

    // rows
    for (int i = 0; i < 5; i++) {
      if (cells.sublist(i * 5, (i + 1) * 5).every((v) => v)) lineCount++;
    }
    // columns
    for (int i = 0; i < 5; i++) {
      bool all = true;
      for (int j = 0; j < 5; j++) {
        if (!cells[i + j * 5]) {
          all = false;
          break;
        }
      }
      if (all) lineCount++;
    }
    // diagonals
    if ([0, 6, 12, 18, 24].every((i) => cells[i])) lineCount++;
    if ([4, 8, 12, 16, 20].every((i) => cells[i])) lineCount++;

    return lineCount.clamp(0, 5);
  }

  /// Calls a number for both boards, checks for a winner, then passes the turn.
  void _callNumber(int number, {required bool byPlayer}) {
    if (gameOver || calledNumbers.contains(number)) return;

    setState(() {
      calledNumbers.add(number);
      lastCalled = number;
      lastCalledByPlayer = byPlayer;

      completedLines = _calculateLines(numbers);
      botCompletedLines = _calculateLines(botNumbers);
      bingoStrike = List.generate(5, (i) => i < completedLines);
      botBingoStrike = List.generate(5, (i) => i < botCompletedLines);

      final playerDone = completedLines >= 5;
      final botDone = botCompletedLines >= 5;

      if (playerDone || botDone) {
        gameOver = true;
        showResult = true;
        if (playerDone && botDone) {
          winner = byPlayer ? "YOU WIN" : "BOT WINS"; // caller wins a tie
        } else {
          winner = playerDone ? "YOU WIN" : "BOT WINS";
        }
      } else {
        playerTurn = !byPlayer;
      }
    });

    if (!gameOver && !playerTurn) {
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) _botMove();
      });
    }
  }

  void _onCellTap(int index) {
    if (gameOver || !playerTurn) return;
    final number = numbers[index];
    if (calledNumbers.contains(number)) return;
    _callNumber(number, byPlayer: true);
  }

  void _botMove() {
    if (!mounted || gameOver || playerTurn) return;

    final options =
    botNumbers.where((n) => !calledNumbers.contains(n)).toList();
    if (options.isEmpty) return;

    _callNumber(options[_random.nextInt(options.length)], byPlayer: false);
  }

  void _exitToMenu() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const Selectmode()),
          (route) => false,
    );
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    const double sideWidth = 64;

    return Scaffold(
      backgroundColor: const Color(0xFF171717),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: const Color(0xFF171717),
        elevation: 0,
        toolbarHeight: 72,
        centerTitle: true,
        leadingWidth: sideWidth,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: CircleAvatar(
              radius: 20,
              backgroundColor: Colors.grey.shade800,
              backgroundImage: user?.photoURL != null
                  ? NetworkImage(user!.photoURL!)
                  : const AssetImage("assets/images/default_avatar.png")
              as ImageProvider,
            ),
          ),
        ),
        title: Uihelper.bingo(
          imgurl: "bingo.png",
          height: 40,
          width: 120,
        ),
        // Same width as leadingWidth so the logo is truly centered.
        actions: [
          SizedBox(
            width: sideWidth,
            child: IconButton(
              onPressed: () => setState(() => showexit = true),
              icon: const Icon(Icons.settings, color: Colors.white),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTurnBanner(),
                const SizedBox(height: 20),
                _buildPlayerRow(
                  user?.displayName ?? 'You',
                  user?.photoURL ?? '',
                  widget.selectedColor,
                  bingoStrike,
                ),
                const SizedBox(height: 10),
                _buildBoard(),
                const SizedBox(height: 20),
                // The bot's board stays hidden; only its progress is shown.
                _buildPlayerRow(
                  "BOT PLAYER",
                  null,
                  Colors.red,
                  botBingoStrike,
                ),
              ],
            ),
          ),
          if (showexit) _exitDialog(),
          if (showResult) _resultDialog(),
        ],
      ),
    );
  }

  Widget _buildTurnBanner() {
    String text;
    Color color;
    if (gameOver) {
      text = "Game over";
      color = Colors.grey.shade700;
    } else if (playerTurn) {
      text = "Your turn - tap a number";
      color = Colors.green.shade700;
    } else {
      text = "Bot is choosing...";
      color = Colors.orange.shade800;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (lastCalled != null) ...[
          const SizedBox(height: 10),
          Text(
            "${lastCalledByPlayer ? 'You' : 'Bot'} called: $lastCalled",
            style: const TextStyle(color: Colors.white70, fontSize: 15),
          ),
        ],
      ],
    );
  }

  Widget _buildBoard() {
    final active = playerTurn || gameOver;

    return Opacity(
      opacity: active ? 1 : 0.6,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xff373c6d),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white),
        ),
        child: GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 5,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          children: List.generate(numbers.length, (index) {
            final number = numbers[index];
            final isCalled = calledNumbers.contains(number);
            return GestureDetector(
              onTap: () => _onCellTap(index),
              child: Container(
                decoration: BoxDecoration(
                  color: isCalled ? Colors.green : widget.selectedColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$number',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _exitDialog() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(0.6),
        child: Center(
          child: Container(
            height: 190,
            width: 250,
            decoration: BoxDecoration(
              color: Colors.grey.shade900,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white70),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      )
                    ],
                  ),
                  child: const Text(
                    "Exit Game",
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  "Do you want to exit the game?",
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.white,
                    fontWeight: FontWeight.w300,
                  ),
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 40,
                      width: 100,
                      child: ElevatedButton(
                        onPressed: () => setState(() => showexit = false),
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(0)),
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text("Cancel"),
                      ),
                    ),
                    const SizedBox(width: 20),
                    SizedBox(
                      height: 40,
                      width: 100,
                      child: ElevatedButton(
                        onPressed: _exitToMenu,
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(0)),
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text("Exit"),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _resultDialog() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(0.3),
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.grey.shade900,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  winner,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton(
                      onPressed: () => setState(() => showResult = false),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                      ),
                      child: const Text("Close"),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _exitToMenu,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text("Main Menu"),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerRow(
      String name, String? photoUrl, Color color, List<bool> strike) {
    return Row(
      children: [
        CircleAvatar(
          radius: 15,
          backgroundImage: photoUrl != null && photoUrl.isNotEmpty
              ? NetworkImage(photoUrl)
              : const AssetImage("assets/images/download.png") as ImageProvider,
        ),
        const SizedBox(width: 15),
        Text(name, style: const TextStyle(color: Colors.white70)),
        const Spacer(),
        ...['B', 'I', 'N', 'G', 'O'].asMap().entries.map((entry) {
          final idx = entry.key;
          final letter = entry.value;
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              border: Border.all(color: color, width: 2),
              borderRadius: BorderRadius.circular(50),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircleAvatar(
                  radius: 10,
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  child: Text(letter),
                ),
                if (strike[idx])
                  CustomPaint(
                    size: const Size(20, 20),
                    painter: CrossStrikePainter(),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class CrossStrikePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2;
    canvas.drawLine(const Offset(0, 0), Offset(size.width, size.height), paint);
    canvas.drawLine(Offset(0, size.height), Offset(size.width, 0), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}