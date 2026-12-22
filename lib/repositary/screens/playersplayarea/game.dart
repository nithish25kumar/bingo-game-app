import 'dart:async';

import 'package:bingo/repositary/screens/widgets/uihelper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Adjust this path to wherever your Selectmode file lives.
import '../selectmode/selectmode.dart';

/// Multiplayer Bingo rules
/// -----------------------
/// 1. Players take turns, in the order they joined the room.
/// 2. On your turn, tap any number on your board. That number is "called":
///    it is marked on EVERY player's board.
/// 3. The turn then passes to the next player.
/// 4. The first player to complete 5 lines (rows, columns, diagonals) wins.
///    If a called number completes 5 lines for several players at once,
///    the player who called it wins.
///
/// Firestore layout
///   rooms/{code}:  calledNumbers: [int], currentTurn: uid, lastCaller: uid,
///                  winner: uid
///   rooms/{code}/players/{uid}: uid, name, photoUrl, color, joinedAt
class Game extends StatefulWidget {
  final Color selectedColor;
  final int selectedTimer;
  final List<int> customBoard;
  final String roomCode;

  const Game({
    super.key,
    required this.selectedColor,
    required this.selectedTimer,
    required this.customBoard,
    required this.roomCode,
  });

  @override
  State<Game> createState() => _GameState();
}

class _GameState extends State<Game> {
  final User? user = FirebaseAuth.instance.currentUser;

  late final DocumentReference<Map<String, dynamic>> _roomRef;
  StreamSubscription? _roomSub;
  StreamSubscription? _playersSub;

  // Synced from Firestore
  List<Map<String, dynamic>> joinedPlayers = []; // sorted by join order
  List<int> calledNumbers = [];
  String? currentTurnUid;
  String? lastCaller;
  String? winnerId;

  // Local state
  late final List<int> numbers;
  int completedLines = 0;
  List<bool> bingoStrike = List.filled(5, false);
  bool showResult = false;
  bool showexit = false;
  bool _claiming = false;

  @override
  void initState() {
    super.initState();
    numbers = widget.customBoard;
    _roomRef =
        FirebaseFirestore.instance.collection('rooms').doc(widget.roomCode);

    _addCurrentPlayerToRoom();
    _listenToRoom();
    _listenToPlayers();
  }

  @override
  void dispose() {
    _roomSub?.cancel();
    _playersSub?.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------- Helpers

  List<String> get _playerUids =>
      joinedPlayers.map((p) => p['uid'] as String).toList();

  /// Whose turn it is. Falls back to the first player who joined when no
  /// turn has been stored yet (or the stored player has left).
  String? get _effectiveTurnUid {
    final uids = _playerUids;
    if (uids.isEmpty) return null;
    if (currentTurnUid != null && uids.contains(currentTurnUid)) {
      return currentTurnUid;
    }
    return uids.first;
  }

  String _nextUidAfter(String uid) {
    final uids = _playerUids;
    if (uids.isEmpty) return uid;
    final i = uids.indexOf(uid);
    if (i == -1) return uids.first;
    return uids[(i + 1) % uids.length];
  }

  String _nameOf(String? uid) {
    if (uid == null) return 'Player';
    if (uid == user?.uid) return 'You';
    final match = joinedPlayers.where((p) => p['uid'] == uid);
    return match.isEmpty ? 'Player' : (match.first['name'] ?? 'Player');
  }

  bool _isMarked(int index) => calledNumbers.contains(numbers[index]);

  // ------------------------------------------------------------ Firebase

  Future<void> _addCurrentPlayerToRoom() async {
    if (user == null) return;

    await _roomRef.collection('players').doc(user!.uid).set({
      'uid': user!.uid,
      'name': user!.displayName ?? 'Guest',
      'photoUrl': user!.photoURL ?? '',
      'color': widget.selectedColor.value,
      'joinedAt': FieldValue.serverTimestamp(),
    });
  }

  void _listenToPlayers() {
    _playersSub = _roomRef.collection('players').snapshots().listen((snapshot) {
      if (!mounted) return;

      final players = snapshot.docs.map((d) => d.data()).toList();
      players.sort((a, b) {
        final ta = a['joinedAt'] as Timestamp?;
        final tb = b['joinedAt'] as Timestamp?;
        if (ta == null && tb == null) {
          return (a['uid'] as String).compareTo(b['uid'] as String);
        }
        if (ta == null) return 1; // not yet confirmed by server -> last
        if (tb == null) return -1;
        final c = ta.compareTo(tb);
        return c != 0 ? c : (a['uid'] as String).compareTo(b['uid'] as String);
      });

      setState(() => joinedPlayers = players);
    });
  }

  void _listenToRoom() {
    _roomSub = _roomRef.snapshots().listen((doc) {
      if (!mounted) return;
      final data = doc.data() ?? {};

      final newWinner = data['winner'] as String?;

      setState(() {
        calledNumbers = ((data['calledNumbers'] ?? []) as List)
            .map((e) => (e as num).toInt())
            .toList();
        currentTurnUid = data['currentTurn'] as String?;
        lastCaller = data['lastCaller'] as String?;

        if (newWinner != null && winnerId == null) showResult = true;
        winnerId = newWinner;

        _updateLines();
      });

      _maybeClaimWin();
    });
  }

  // ---------------------------------------------------------- Game logic

  void _updateLines() {
    final cells = List.generate(25, _isMarked);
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

    completedLines = lineCount.clamp(0, 5);
    bingoStrike = List.generate(5, (i) => i < completedLines);
  }

  /// Claim the win once this board has 5 lines and nobody has won yet.
  Future<void> _maybeClaimWin() async {
    if (user == null || completedLines < 5 || winnerId != null || _claiming) {
      return;
    }
    _claiming = true;

    // Tie-break: the player who called the number claims first.
    if (lastCaller != user!.uid) {
      await Future.delayed(const Duration(milliseconds: 700));
    }
    if (!mounted) return;

    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(_roomRef);
        if (snap.data()?['winner'] == null) {
          tx.update(_roomRef, {'winner': user!.uid});
        }
      });
    } catch (_) {
      _claiming = false; // allow a retry on the next snapshot
    }
  }

  Future<void> _onCellTap(int index) async {
    if (user == null || winnerId != null) return;

    if (_effectiveTurnUid != user!.uid) {
      _showMessage("Wait for your turn");
      return;
    }

    final number = numbers[index];
    if (calledNumbers.contains(number)) return;

    final uid = user!.uid;
    final uids = _playerUids;
    final next = _nextUidAfter(uid);

    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(_roomRef);
        final data = snap.data() ?? {};

        if (data['winner'] != null) return;

        final called = List<dynamic>.from(data['calledNumbers'] ?? []);
        if (called.contains(number)) return;

        // Reject if somebody else still holds the turn.
        final stored = data['currentTurn'] as String?;
        if (stored != null && stored != uid && uids.contains(stored)) return;

        tx.update(_roomRef, {
          'calledNumbers': [...called, number],
          'currentTurn': next,
          'lastCaller': uid,
        });
      });
    } catch (_) {
      _showMessage("Couldn't play that move. Try again.");
    }
  }

  /// Leave the room (hand over the turn if needed) and go to mode select.
  Future<void> _leaveGame() async {
    final uid = user?.uid;
    final wasMyTurn = uid != null && _effectiveTurnUid == uid;
    final next = uid != null ? _nextUidAfter(uid) : null;
    final othersRemain = joinedPlayers.length > 1;

    await _roomSub?.cancel();
    await _playersSub?.cancel();

    try {
      if (uid != null) {
        if (wasMyTurn && othersRemain) {
          await _roomRef.update({'currentTurn': next});
        }
        await _roomRef.collection('players').doc(uid).delete();
      }
    } catch (_) {
      // Leaving should never be blocked by a network error.
    }

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const Selectmode()),
          (route) => false,
    );
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: const Duration(seconds: 1),
        ),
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
                _buildPlayersList(),
                const SizedBox(height: 24),
                _buildBoard(),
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
    final turnUid = _effectiveTurnUid;
    final myTurn = turnUid != null && turnUid == user?.uid;
    final gameOver = winnerId != null;

    String text;
    Color color;
    if (gameOver) {
      text = "Game over";
      color = Colors.grey.shade700;
    } else if (myTurn) {
      text = "Your turn - tap a number";
      color = Colors.green.shade700;
    } else {
      text = "Waiting for ${_nameOf(turnUid)}...";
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
        if (calledNumbers.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            "Last number: ${calledNumbers.last}",
            style: const TextStyle(color: Colors.white70, fontSize: 15),
          ),
        ],
      ],
    );
  }

  Widget _buildPlayersList() {
    final turnUid = _effectiveTurnUid;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPlayerRow(
          user?.displayName ?? 'You',
          user?.photoURL ?? '',
          isTurn: turnUid != null && turnUid == user?.uid,
        ),
        ...joinedPlayers.where((p) => p['uid'] != user?.uid).map(
              (p) => Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _buildPlayerRow(
              p['name'] ?? 'Player',
              p['photoUrl'] ?? '',
              isTurn: turnUid != null && turnUid == p['uid'],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBoard() {
    final myTurn = _effectiveTurnUid == user?.uid;
    final active = myTurn || winnerId != null;

    return Opacity(
      opacity: active ? 1 : 0.6,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xff373c6d),
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.red, width: 2),
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        "BINGO"[index],
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      if (bingoStrike[index])
                        CustomPaint(
                          size: const Size(40, 40),
                          painter: CrossStrikePainter(),
                        ),
                    ],
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 5,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: List.generate(numbers.length, (index) {
                return GestureDetector(
                  onTap: () => _onCellTap(index),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _isMarked(index)
                          ? Colors.green
                          : widget.selectedColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${numbers[index]}',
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
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerRow(String name, String? photoUrl,
      {required bool isTurn}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isTurn ? Colors.greenAccent : Colors.transparent,
              width: 2,
            ),
          ),
          child: CircleAvatar(
            radius: 15,
            backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                ? NetworkImage(photoUrl)
                : const AssetImage("assets/images/default_avatar.png")
            as ImageProvider,
          ),
        ),
        const SizedBox(width: 15),
        Text(
          name,
          style: TextStyle(
            color: isTurn ? Colors.white : Colors.white70,
            fontWeight: isTurn ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        if (isTurn) ...[
          const SizedBox(width: 10),
          const Icon(Icons.circle, size: 10, color: Colors.greenAccent),
        ],
      ],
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
                        onPressed: _leaveGame,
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
    final iWon = winnerId == user?.uid;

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
                  iWon ? "YOU WIN" : "${_nameOf(winnerId).toUpperCase()} WINS",
                  textAlign: TextAlign.center,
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
                      onPressed: _leaveGame,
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