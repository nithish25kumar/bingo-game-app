import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../domain/constants/appcolors.dart';
import '../../../domain/logic/bingo_rules.dart';
import '../../../domain/services/app_services.dart';
import '../widgets/app_page.dart';
import '../widgets/game_table.dart';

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
/// A player who takes longer than 30 seconds can be skipped. Their turns are
/// passed over until they say they are back.
///
/// Firestore layout
///   rooms/{code}:  calledNumbers: [int], currentTurn: uid, lastCaller: uid,
///                  winner: uid
///                  awayPlayers: [uid]
///   rooms/{code}/players/{uid}: uid, name, photoUrl, color, joinedAt
class Game extends StatefulWidget {
  final Color selectedColor;
  final List<int> customBoard;
  final String roomCode;

  const Game({
    super.key,
    required this.selectedColor,
    required this.customBoard,
    required this.roomCode,
  });

  @override
  State<Game> createState() => _GameState();
}

class _GameState extends State<Game> {
  static const Duration _skipAfter = Duration(seconds: 30);

  final user = AppServices.user;

  late final DocumentReference<Map<String, dynamic>> _roomRef;
  StreamSubscription? _roomSub;
  StreamSubscription? _playersSub;

  // Synced from Firestore
  List<Map<String, dynamic>> joinedPlayers = []; // sorted by join order
  List<int> calledNumbers = [];
  String? currentTurnUid;
  String? lastCaller;
  List<String> awayUids = []; // skipped, and not back yet
  String? winnerId;
  String _resultText = ''; // kept, as the winner may leave the room first

  // Local state
  late final List<int> numbers = widget.customBoard;
  bool _playing = false; // waiting for our own call to be saved
  bool _claiming = false;

  // Runs while we wait for one call by somebody else
  Timer? _skipTimer;
  (String?, int)? _watchedTurn;
  bool _canSkip = false;

  @override
  void initState() {
    super.initState();
    _roomRef = AppServices.room(widget.roomCode);

    _addCurrentPlayerToRoom();
    _listenToRoom();
    _listenToPlayers();
  }

  @override
  void dispose() {
    _roomSub?.cancel();
    _playersSub?.cancel();
    _skipTimer?.cancel();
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
    final i = uids.indexOf(uid);
    final others = [...uids.skip(i + 1), ...uids.take(i < 0 ? 0 : i)];
    return others.firstWhere((u) => !awayUids.contains(u), orElse: () => uid);
  }

  String _nameOf(String? uid) {
    if (uid == null) return 'Player';
    if (uid == user?.uid) return 'You';
    final match = joinedPlayers.where((p) => p['uid'] == uid);
    return match.isEmpty ? 'Player' : (match.first['name'] ?? 'Player');
  }

  // ------------------------------------------------------------ Firebase

  /// Merges, so the join time set in the lobby (the turn order) is kept.
  Future<void> _addCurrentPlayerToRoom() async {
    if (user == null) return;

    await _roomRef.collection('players').doc(user!.uid).set({
      'uid': user!.uid,
      'name': user!.displayName ?? 'Guest',
      'photoUrl': user!.photoURL ?? '',
      'color': widget.selectedColor.toARGB32(),
    }, SetOptions(merge: true));
  }

  void _listenToPlayers() {
    _playersSub = _roomRef.collection('players').snapshots().listen((snapshot) {
      if (!mounted) return;

      final players =
          snapshot.docs.map((d) => {...d.data(), 'uid': d.id}).toList();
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
      _watchTurn();
    });
  }

  void _listenToRoom() {
    _roomSub = _roomRef.snapshots().listen((doc) {
      if (!mounted) return;
      final data = doc.data() ?? {};

      final newWinner = data['winner'] as String?;
      var justEnded = false;

      setState(() {
        calledNumbers = ((data['calledNumbers'] ?? []) as List)
            .map((e) => (e as num).toInt())
            .toList();
        currentTurnUid = data['currentTurn'] as String?;
        lastCaller = data['lastCaller'] as String?;
        awayUids = List<String>.from(data['awayPlayers'] ?? []);

        justEnded = newWinner != null && winnerId == null;
        winnerId = newWinner;
      });

      _watchTurn();

      if (justEnded) {
        setState(() => _resultText =
            winnerId == user?.uid ? 'You win!' : '${_nameOf(winnerId)} wins');
        _announceResult();
      } else {
        _maybeClaimWin();
      }
    });
  }

  // ---------------------------------------------------------- Game logic

  /// Offers to skip the current player when their call takes too long.
  void _watchTurn() {
    final turn = (_effectiveTurnUid, calledNumbers.length);
    if (turn == _watchedTurn && winnerId == null) return;
    _watchedTurn = turn;
    _skipTimer?.cancel();
    setState(() => _canSkip = false);

    if (winnerId != null || turn.$1 == null || turn.$1 == user?.uid) return;
    _skipTimer = Timer(_skipAfter, () => setState(() => _canSkip = true));
  }

  Future<void> _skipPlayer(String uid) async {
    final calls = calledNumbers.length;
    final next = _nextUidAfter(uid);
    setState(() => _canSkip = false);
    try {
      await AppServices.firestore.runTransaction((tx) async {
        final data = (await tx.get(_roomRef)).data() ?? {};
        // They called after all, or somebody else has skipped them already.
        final stored = data['currentTurn'] as String?;
        final storedCalls = (data['calledNumbers'] ?? []) as List;
        if (stored != currentTurnUid || storedCalls.length != calls) return;

        tx.update(_roomRef, {
          'currentTurn': next,
          'awayPlayers': FieldValue.arrayUnion([uid]),
        });
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _canSkip = true);
      showMessage(context, "Couldn't skip the turn. Try again.");
    }
  }

  void _comeBack() {
    _roomRef.update({
      'awayPlayers': FieldValue.arrayRemove([user!.uid]),
    }).catchError((Object e) {
      debugPrint('Could not come back: $e');
    });
  }

  /// Claim the win once this board has 5 lines and nobody has won yet.
  Future<void> _maybeClaimWin() async {
    if (user == null ||
        winnerId != null ||
        _claiming ||
        BingoRules.score(numbers, calledNumbers) < BingoRules.linesToWin) {
      return;
    }
    _claiming = true;

    // Tie-break: the player who called the number claims first.
    if (lastCaller != user!.uid) {
      await Future.delayed(const Duration(milliseconds: 700));
    }
    if (!mounted) return;

    try {
      await AppServices.firestore.runTransaction((tx) async {
        final snap = await tx.get(_roomRef);
        if (snap.data()?['winner'] == null) {
          tx.update(_roomRef, {'winner': user!.uid});
        }
      });
    } catch (_) {
      _claiming = false; // allow a retry on the next snapshot
    }
  }

  Future<void> _onTapNumber(int number) async {
    if (user == null || winnerId != null) return;

    if (_effectiveTurnUid != user!.uid) {
      showMessage(context, 'Wait for your turn');
      return;
    }

    if (_playing || calledNumbers.contains(number)) return;
    _playing = true;

    final uid = user!.uid;
    final uids = _playerUids;
    final next = _nextUidAfter(uid);

    try {
      await AppServices.firestore.runTransaction((tx) async {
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
      if (mounted) {
        showMessage(context, "Couldn't play that move. Try again.");
      }
    } finally {
      _playing = false;
    }
  }

  /// Goes back to the menu, handing over the turn if needed.
  void _leaveGame() {
    final uid = user?.uid;
    if (uid != null) {
      final batch = AppServices.firestore.batch();
      if (_effectiveTurnUid == uid && joinedPlayers.length > 1) {
        batch.update(_roomRef, {'currentTurn': _nextUidAfter(uid)});
      }
      batch.delete(_roomRef.collection('players').doc(uid));
      // Not awaited: offline, this only completes once back online.
      batch.commit().catchError((Object e) {
        debugPrint('Could not leave the room: $e');
      });
    }
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  Future<void> _announceResult() async {
    // Close a "leave game?" question that is still open.
    Navigator.popUntil(context, (route) => route is PageRoute);
    final choice = await showResult(context, headline: _resultText);
    if (mounted && choice == ResultChoice.menu) _leaveGame();
  }

  Future<void> _onExit() async {
    if (winnerId != null ||
        await confirmLeave(context, 'The others will carry on without you.')) {
      if (mounted) _leaveGame();
    }
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    final turnUid = _effectiveTurnUid;

    final String status;
    if (winnerId != null) {
      status = _resultText;
    } else if (turnUid == null) {
      status = 'Joining the game';
    } else if (turnUid == user?.uid) {
      status = 'Your turn';
    } else {
      status = "${_nameOf(turnUid)}'s turn";
    }

    return GameTable(
      color: widget.selectedColor,
      numbers: numbers,
      called: calledNumbers.toSet(),
      lastCalled: calledNumbers.isEmpty ? null : calledNumbers.last,
      status: status,
      detail: calledNumbers.isEmpty
          ? 'Call any number when it is your turn'
          : '${_nameOf(lastCaller)} called ${calledNumbers.last}',
      onTapNumber: _onTapNumber,
      onExit: _onExit,
      rivals: _buildPlayers(turnUid),
      action: _buildAction(turnUid),
    );
  }

  Widget? _buildAction(String? turnUid) {
    if (winnerId != null) return null;
    if (awayUids.contains(user?.uid)) {
      return PrimaryButton(
          label: "You were skipped. I'm back", onPressed: _comeBack);
    }
    if (_canSkip && turnUid != null) {
      return PrimaryButton(
        label: 'Skip ${_nameOf(turnUid)}',
        onPressed: () => _skipPlayer(turnUid),
      );
    }
    return null;
  }

  Widget _buildPlayers(String? turnUid) {
    return PaperPanel(
      padding: const EdgeInsets.all(14),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        children: [
          for (final player in joinedPlayers)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      width: 2.5,
                      color: player['uid'] == turnUid && winnerId == null
                          ? widget.selectedColor
                          : Colors.transparent,
                    ),
                  ),
                  child: PlayerAvatar(
                    name: player['name'] ?? 'Player',
                    photoUrl: player['photoUrl'],
                    radius: 16,
                  ),
                ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 110),
                  child: Text(
                    awayUids.contains(player['uid'])
                        ? '${_nameOf(player['uid'])} (away)'
                        : _nameOf(player['uid']),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium!
                        .copyWith(color: AppColors.ink),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
