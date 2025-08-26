import 'package:bingo/repositary/screens/widgets/uihelper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../splashpage/splashscreen.dart';
import 'dart:math';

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
  User? user = FirebaseAuth.instance.currentUser;
  int completedLines = 0;
  List<bool> bingoStrike = [false, false, false, false, false];

  int botCompletedLines = 0;
  List<bool> botBingoStrike = [false, false, false, false, false];

  late List<int> numbers;
  late List<int> botNumbers;
  List<bool> selectedCells = List.generate(25, (index) => false);
  List<bool> botSelectedCells = List.generate(25, (index) => false);

  bool showResult = false;
  String winner = ""; // To show winner name
  bool showexit = false;

  @override
  void initState() {
    super.initState();
    numbers = widget.customBoard;
    botNumbers = List<int>.from(numbers);
    botNumbers.shuffle(Random());
  }

  void checkBingo() {
    int newCompletedLines = _calculateLines(selectedCells);
    setState(() {
      completedLines = newCompletedLines;
      bingoStrike = List.generate(5, (i) => i < completedLines);
      if (completedLines == 5 && botCompletedLines < 5) {
        winner = "YOU WIN";
        showResult = true;
      }
    });
  }

  void checkBotBingo() {
    int newCompletedLines = _calculateLines(botSelectedCells);
    setState(() {
      botCompletedLines = newCompletedLines;
      botBingoStrike = List.generate(5, (i) => i < botCompletedLines);
      if (botCompletedLines == 5 && completedLines < 5) {
        winner = "BOT WINS";
        showResult = true;
      }
    });
  }

  int _calculateLines(List<bool> cells) {
    int lineCount = 0;
    // rows
    for (int i = 0; i < 5; i++) {
      if (cells.sublist(i * 5, (i + 1) * 5).every((v) => v)) lineCount++;
    }
    // columns
    for (int i = 0; i < 5; i++) {
      bool allSelected = true;
      for (int j = 0; j < 5; j++) {
        if (!cells[i + j * 5]) {
          allSelected = false;
          break;
        }
      }
      if (allSelected) lineCount++;
    }
    // diagonals
    if ([0, 6, 12, 18, 24].every((i) => cells[i])) lineCount++;
    if ([4, 8, 12, 16, 20].every((i) => cells[i])) lineCount++;
    return lineCount.clamp(0, 5);
  }

  void botMove() {
    if (showResult) return;

    List<int> unselected = [];
    for (int i = 0; i < botSelectedCells.length; i++) {
      if (!botSelectedCells[i]) unselected.add(i);
    }

    if (unselected.isNotEmpty) {
      final move = (unselected..shuffle()).first;
      final selectedNumber = botNumbers[move];

      setState(() {
        // Mark bot's board
        botSelectedCells[move] = true;

        // Mark same number on player's board
        final playerIndex = numbers.indexOf(selectedNumber);
        if (playerIndex != -1) selectedCells[playerIndex] = true;

        checkBotBingo();
        checkBingo();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF171717),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Color(0xFF171717),
        leadingWidth: 80,
        leading: Padding(
          padding: EdgeInsets.only(left: 0),
          child: Align(
            alignment: Alignment.center,
            child: GestureDetector(
              onTap: () {},
              child: CircleAvatar(
                radius: 30,
                backgroundImage: user?.photoURL != null
                    ? NetworkImage(user!.photoURL!)
                    : AssetImage("assets/images/default_avatar.png")
                        as ImageProvider,
              ),
            ),
          ),
        ),
        title: Uihelper.bingo(
          imgurl: "bingo.png",
          height: 40,
          width: 120,
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                showexit = true;
              });
            },
            icon: Icon(
              Icons.settings,
              color: Colors.white,
            ),
          )
        ],
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20, top: 10, right: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 20),
                _buildPlayerRow(user?.displayName ?? 'You',
                    user?.photoURL ?? '', widget.selectedColor, bingoStrike),
                SizedBox(height: 10),
                Expanded(
                  child: _buildBoard(numbers, selectedCells, true),
                ),
                SizedBox(height: 20),
                _buildPlayerRow(
                    "  BOT PLAYER", null, Colors.red, botBingoStrike),
                SizedBox(height: 10),
                Expanded(
                  child: _buildBoard(botNumbers, botSelectedCells, false),
                ),
              ],
            ),
          ),
          if (showexit) _exitDialog(context),
          if (showResult) _resultDialog(),
        ],
      ),
    );
  }

  Widget _buildBoard(List<int> boardNumbers, List<bool> cells, bool isPlayer) {
    return Container(
      height: 300,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Color(0xff373c6d),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: GridView.count(
          crossAxisCount: 5,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          children: boardNumbers.asMap().entries.map((entry) {
            final index = entry.key;
            final num = entry.value;
            final isSelected = cells[index];
            return GestureDetector(
              onTap: isPlayer
                  ? () {
                      if (!cells[index] && !showResult) {
                        final selectedNumber = boardNumbers[index];

                        setState(() {
                          cells[index] = true;

                          final botIndex = botNumbers.indexOf(selectedNumber);
                          if (botIndex != -1) botSelectedCells[botIndex] = true;

                          checkBingo();
                          checkBotBingo();
                        });

                        Future.delayed(Duration(milliseconds: 500), () {
                          botMove();
                        });
                      }
                    }
                  : null,
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isPlayer ? Colors.green : Colors.red)
                      : widget.selectedColor,
                  borderRadius: BorderRadius.circular(0),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$num',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _exitDialog(BuildContext context) {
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
                SizedBox(height: 10),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      )
                    ],
                  ),
                  child: Text(
                    "Close App",
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                SizedBox(height: 20),
                Text(
                  "Do you want to exit the game?",
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.white,
                    fontWeight: FontWeight.w300,
                  ),
                ),
                SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 40,
                      width: 100,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            showexit = false;
                          });
                        },
                        child: Text("Cancel"),
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(0)),
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(width: 20),
                    SizedBox(
                      height: 40,
                      width: 100,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => Splashscreen()),
                          );
                        },
                        child: Text("Exit"),
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(0)),
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                )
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
            padding: EdgeInsets.all(20),
            margin: EdgeInsets.symmetric(horizontal: 20),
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
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      showResult = false;
                    });
                  },
                  child: Text("Close"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                  ),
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
              : AssetImage("assets/images/default_avatar.png") as ImageProvider,
        ),
        SizedBox(width: 15),
        Text(name, style: TextStyle(color: Colors.white70)),
        Spacer(),
        ...['B', 'I', 'N', 'G', 'O'].asMap().entries.map(
          (entry) {
            final idx = entry.key;
            final letter = entry.value;
            return Container(
              margin: EdgeInsets.symmetric(horizontal: 2),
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
                      size: Size(20, 20),
                      painter: CrossStrikePainter(),
                    ),
                ],
              ),
            );
          },
        ).toList(),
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
    canvas.drawLine(Offset(0, 0), Offset(size.width, size.height), paint);
    canvas.drawLine(Offset(0, size.height), Offset(size.width, 0), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
